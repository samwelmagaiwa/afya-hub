package tz.healthcare.modules.encounter.application.service;

import java.time.Clock;
import java.time.Duration;
import java.time.Instant;
import java.util.List;
import java.util.Map;
import java.util.Set;
import java.util.UUID;

import org.springframework.stereotype.Service;
import org.springframework.transaction.annotation.Transactional;

import tz.healthcare.modules.encounter.application.service.EncounterAccessPolicy.Reader;
import tz.healthcare.modules.encounter.application.dto.EncounterDtos.AddRecordCommand;
import tz.healthcare.modules.encounter.application.dto.EncounterDtos.EncounterView;
import tz.healthcare.modules.encounter.application.dto.EncounterDtos.RecordList;
import tz.healthcare.modules.encounter.application.dto.EncounterDtos.RecordView;
import tz.healthcare.modules.encounter.application.dto.EncounterDtos.Started;
import tz.healthcare.modules.encounter.domain.enums.EncounterStatus;
import tz.healthcare.modules.encounter.domain.enums.RecordType;
import tz.healthcare.modules.encounter.domain.model.ClinicalRecord;
import tz.healthcare.modules.encounter.domain.model.Encounter;
import tz.healthcare.modules.encounter.domain.repository.EncounterRepository;
import tz.healthcare.shared.audit.AuditEntry;
import tz.healthcare.shared.audit.AuditOutcome;
import tz.healthcare.shared.audit.AuditRecorder;
import tz.healthcare.shared.crypto.FieldCipher;
import tz.healthcare.shared.error.DomainExceptions.Conflict;
import tz.healthcare.shared.error.DomainExceptions.Forbidden;
import tz.healthcare.shared.error.DomainExceptions.NotFound;
import tz.healthcare.shared.error.DomainExceptions.RuleViolation;
import tz.healthcare.shared.idempotency.IdempotencyKey;
import tz.healthcare.shared.ports.AppointmentDirectory;
import tz.healthcare.shared.ports.AppointmentOutcomes;
import tz.healthcare.shared.ports.PatientDirectory;
import tz.healthcare.shared.security.AccessMatrix;
import tz.healthcare.shared.security.Actor;
import tz.healthcare.shared.security.CurrentActor;
import tz.healthcare.shared.security.Permission;
import tz.healthcare.shared.validation.PlainText;

/**
 * Encounters and the clinical records written in them. The only way in is a care relationship: the responsible
 * professional (verified and current now) or the patient the record is about. Every read of clinical content writes an
 * audit entry first and fails if it cannot. Threat model: docs/security/PHASE4A_THREAT_MODEL.md.
 */
@Service
public class EncounterService {

	private static final Duration OPENS_BEFORE_START = Duration.ofMinutes(15);
	private static final Duration CLOSES_AFTER_END = Duration.ofHours(4);
	private static final int MAX_RECORDS = 100;
	private static final int MAX_BODY = 4000;
	private static final int MAX_PAGE = 100;
	/** IN_PROGRESS is startable so that a start that was cut short between the two modules heals on retry. */
	private static final Set<String> STARTABLE = Set.of("CONFIRMED", "CHECKED_IN", "IN_PROGRESS");
	private static final Set<String> HOME_STARTABLE = Set.of("CHECKED_IN", "IN_PROGRESS");

	private final EncounterRepository repository;
	private final ClinicianAccess clinicians;
	private final AppointmentDirectory appointments;
	private final AppointmentOutcomes outcomes;
	private final EncounterAccessPolicy policy;
	private final PatientDirectory patients;
	private final AuditRecorder audit;
	private final FieldCipher cipher;
	private final Clock clock = Clock.systemUTC();

	EncounterService(EncounterRepository repository, ClinicianAccess clinicians, AppointmentDirectory appointments,
			AppointmentOutcomes outcomes, EncounterAccessPolicy policy, PatientDirectory patients, AuditRecorder audit, FieldCipher cipher) {
		this.repository = repository;
		this.clinicians = clinicians;
		this.appointments = appointments;
		this.outcomes = outcomes;
		this.policy = policy;
		this.patients = patients;
		this.audit = audit;
		this.cipher = cipher;
	}

	// ---- the professional ----

	/** Starts the consultation for an appointment assigned to the caller. Asking again returns the same encounter. */
	@Transactional("encountersTx")
	public Started start(UUID appointmentId) {
		Actor actor = CurrentActor.require();
		var clinician = clinicians.require(actor, Permission.ENCOUNTER_DOCUMENT);
		var appointment = appointments.find(appointmentId)
				.filter(a -> a.professionalId().equals(clinician.professionalId()))
				.orElseThrow(() -> new NotFound("Appointment not found."));
		var existing = repository.findByAppointment(appointmentId);
		if (existing.isPresent()) {
			return new Started(EncounterView.of(existing.get()), false);
		}
		Instant now = clock.instant();
		if (!STARTABLE.contains(appointment.status())) {
			throw new RuleViolation("Only a confirmed appointment can start a consultation.");
		}
		if ("HOME_VISIT".equals(appointment.mode()) && !HOME_STARTABLE.contains(appointment.status())) {
			throw new RuleViolation("Record your arrival at the patient's home before starting the consultation.");
		}
		if (now.isBefore(appointment.startsAt().minus(OPENS_BEFORE_START))
				|| now.isAfter(appointment.endsAt().plus(CLOSES_AFTER_END))) {
			throw new RuleViolation("The consultation can be started from 15 minutes before the appointment until 4 hours after it ends.");
		}
		Encounter encounter = new Encounter(UUID.randomUUID(), appointment.id(), appointment.patientId(),
				appointment.subjectId(), appointment.subjectPublicId(), appointment.subjectRelationship(),
				appointment.professionalId(), clinician.displayName(), appointment.facilityId(), appointment.family(),
				appointment.mode(), EncounterStatus.IN_PROGRESS, now, null);
		if (!repository.insertIfAbsent(encounter)) {
			// A parallel request started it first; both callers get the one encounter.
			return new Started(EncounterView.of(repository.findByAppointment(appointmentId)
					.orElseThrow(() -> new Conflict("Try again."))), false);
		}
		// The appointment moves in its own transaction and the step is idempotent: if this one then fails, the start can
		// be repeated. If the appointment cannot move (cancelled meanwhile), this start is undone.
		if (!outcomes.markInProgress(appointment.id(), appointment.professionalId(), actor.userId())) {
			throw new Conflict("The appointment changed. Reload and try again.");
		}
		audit.record(AuditEntry.of("ENCOUNTER_STARTED", AuditOutcome.SUCCESS, actor.userId(), "encounter",
				encounter.id().toString(), Map.of()));
		return new Started(EncounterView.of(encounter), true);
	}

	/**
	 * Writes a signed clinical record. The key is required: a double tap must not write a note twice. After the
	 * encounter is completed only an amending record is accepted. A record is never changed once written.
	 */
	@Transactional("encountersTx")
	public RecordView addRecord(UUID encounterId, AddRecordCommand c, String idempotencyKey) {
		Actor actor = CurrentActor.require();
		var clinician = clinicians.require(actor, Permission.ENCOUNTER_DOCUMENT);
		String key = IdempotencyKey.validate(idempotencyKey);
		if (key == null) {
			throw new RuleViolation("An Idempotency-Key header is required.");
		}
		RecordType type = recordType(c.type());
		String body = checkedBody(c.body());
		String requestHash = cipher.blindIndex("encounter.record|" + encounterId + "|" + type + "|" + c.amendsRecordId()
				+ "|" + body);
		var prior = repository.findIdempotent(actor.userId(), key);
		if (prior.isPresent()) {
			IdempotencyKey.requireSameRequest(prior.get(), requestHash);
			return repository.findRecord(prior.get().resourceId()).filter(r -> r.encounterId().equals(encounterId))
					.map(this::recordView).orElseThrow(EncounterService::notFound);
		}

		// The encounter row is locked until this transaction ends: writing and completing take turns.
		Encounter e = repository.lock(encounterId).filter(x -> x.professionalId().equals(clinician.professionalId()))
				.orElseThrow(EncounterService::notFound);
		if (e.status() == EncounterStatus.COMPLETED && c.amendsRecordId() == null) {
			throw new RuleViolation("The consultation is completed. Add an amending record that refers to the one it corrects.");
		}
		if (c.amendsRecordId() != null && !repository.recordExists(encounterId, c.amendsRecordId())) {
			throw new RuleViolation("The record to amend was not found in this consultation.");
		}
		if (repository.countRecords(encounterId) >= MAX_RECORDS) {
			throw new RuleViolation("This consultation already has the most records allowed.");
		}
		Instant now = clock.instant();
		UUID id = UUID.randomUUID();
		ClinicalRecord record = new ClinicalRecord(id, encounterId, type, cipher.encrypt(body, context(id)),
				clinician.professionalId(), clinician.displayName(), c.amendsRecordId(), now);
		repository.insertRecord(record, now);
		repository.storeIdempotent(actor.userId(), key, requestHash, id, now);
		audit.record(AuditEntry.of("CLINICAL_RECORD_ADDED", AuditOutcome.SUCCESS, actor.userId(), "encounter",
				encounterId.toString(), Map.of("type", type.name())));
		return new RecordView(id, type.name(), body, record.authorName(), c.amendsRecordId(), now);
	}

	@Transactional("encountersTx")
	public EncounterView complete(UUID encounterId) {
		Actor actor = CurrentActor.require();
		var clinician = clinicians.require(actor, Permission.ENCOUNTER_DOCUMENT);
		Encounter e = repository.lock(encounterId).filter(x -> x.professionalId().equals(clinician.professionalId()))
				.orElseThrow(EncounterService::notFound);
		if (e.status() != EncounterStatus.IN_PROGRESS) {
			throw new RuleViolation("The consultation is already completed.");
		}
		if (repository.countRecords(encounterId) == 0) {
			throw new RuleViolation("Write at least one record before completing the consultation.");
		}
		// The appointment is closed first and the step is idempotent: if completing the encounter then fails, a retry
		// finds the appointment already done and finishes the encounter.
		boolean appointmentDone = outcomes.markCompleted(e.appointmentId(), e.professionalId(), actor.userId());
		if (!repository.complete(encounterId, clock.instant())) {
			throw new Conflict("The consultation changed. Reload and try again.");
		}
		audit.record(AuditEntry.of("ENCOUNTER_COMPLETED", AuditOutcome.SUCCESS, actor.userId(), "encounter",
				encounterId.toString(), Map.of("appointment", appointmentDone ? "COMPLETED" : "UNCHANGED")));
		return EncounterView.of(repository.find(encounterId).orElseThrow(EncounterService::notFound));
	}

	// ---- reading: the professional or the patient it is about ----

	@Transactional(value = "encountersTx", readOnly = true)
	public EncounterView get(UUID encounterId) {
		Actor actor = CurrentActor.require();
		Encounter e = repository.find(encounterId).orElseThrow(EncounterService::notFound);
		Reader reader = policy.readerOf(actor, e);
		if (reader == null) {
			throw notFound();
		}
		audit.record(AuditEntry.of("ENCOUNTER_READ", AuditOutcome.SUCCESS, actor.userId(), "encounter",
				encounterId.toString(), Map.of("reader", reader.name())));
		return EncounterView.of(e);
	}

	@Transactional(value = "encountersTx", readOnly = true)
	public RecordList records(UUID encounterId) {
		Actor actor = CurrentActor.require();
		Encounter e = repository.find(encounterId).orElseThrow(EncounterService::notFound);
		Reader reader = policy.readerOf(actor, e);
		if (reader == null) {
			throw notFound();
		}
		List<RecordView> items = repository.records(encounterId).stream().map(this::recordView).toList();
		// The entry is written before the content is returned; if it cannot be written the read fails.
		audit.record(AuditEntry.of("CLINICAL_RECORD_READ", AuditOutcome.SUCCESS, actor.userId(), "encounter",
				encounterId.toString(), Map.of("reader", reader.name(), "count", String.valueOf(items.size()))));
		return new RecordList(items);
	}

	@Transactional(value = "encountersTx", readOnly = true)
	public List<EncounterView> mineAsProfessional(String status, Instant from, Instant to, Integer size) {
		Actor actor = CurrentActor.require();
		var clinician = clinicians.require(actor, Permission.PATIENT_RECORD_READ_ASSIGNED);
		Period p = period(from, to);
		List<EncounterView> items = repository
				.findByProfessional(clinician.professionalId(), status(status), p.from(), p.to(), page(size)).stream()
				.map(EncounterView::of).toList();
		auditList(actor, "PROVIDER", items.size());
		return items;
	}

	@Transactional(value = "encountersTx", readOnly = true)
	public List<EncounterView> mineAsPatient(String status, Instant from, Instant to, Integer size) {
		Actor actor = CurrentActor.require();
		var patient = requirePatient(actor);
		Period p = period(from, to);
		List<EncounterView> items = repository
				.findByPatient(patient.patientId(), status(status), p.from(), p.to(), page(size)).stream()
				.filter(e -> e.subjectId().equals(patient.patientId())
						|| patients.findDependant(patient.patientId(), e.subjectId()).isPresent())
				.map(EncounterView::of).toList();
		auditList(actor, "PATIENT", items.size());
		return items;
	}

	// ---- helpers ----

	private void auditList(Actor actor, String reader, int count) {
		audit.record(AuditEntry.of("ENCOUNTER_LIST_READ", AuditOutcome.SUCCESS, actor.userId(), "encounter", null,
				Map.of("reader", reader, "count", String.valueOf(count))));
	}

	private PatientDirectory.PatientRef requirePatient(Actor actor) {
		if (!AccessMatrix.of("PATIENT").contains(Permission.PATIENT_RECORD_READ_OWN)) {
			throw new Forbidden("Access is denied.");
		}
		return patients.findByUser(actor.userId()).orElseThrow(() -> new Forbidden("Access is denied."));
	}

	private RecordView recordView(ClinicalRecord r) {
		return new RecordView(r.id(), r.type().name(), cipher.decrypt(r.bodyEnc(), context(r.id())), r.authorName(),
				r.amendsRecordId(), r.signedAt());
	}

	/** Binds the ciphertext to its record, so it cannot be copied to another row and still be read. */
	private static String context(UUID recordId) {
		return "clinical-record|" + recordId;
	}

	private static RecordType recordType(String value) {
		try {
			return RecordType.valueOf(value);
		}
		catch (IllegalArgumentException | NullPointerException ex) {
			throw new RuleViolation("The record type is not recognised.");
		}
	}

	private static String checkedBody(String body) {
		if (body == null || body.isBlank()) {
			throw new RuleViolation("The record cannot be empty.");
		}
		String text = PlainText.checkClinical(body.strip());
		if (text.length() > MAX_BODY) {
			throw new RuleViolation("The record can be at most " + MAX_BODY + " characters.");
		}
		return text;
	}

	private record Period(Instant from, Instant to) {
	}

	private Period period(Instant from, Instant to) {
		Instant now = clock.instant();
		Duration twoYears = Duration.ofDays(730);
		for (Instant t : new Instant[] { from, to }) {
			if (t != null && (t.isBefore(now.minus(twoYears)) || t.isAfter(now.plus(twoYears)))) {
				throw new RuleViolation("The period is out of range.");
			}
		}
		Instant start = from == null ? now.minus(Duration.ofDays(365)) : from;
		Instant stop = to == null ? now.plus(Duration.ofDays(1)) : to;
		if (!stop.isAfter(start)) {
			throw new RuleViolation("The period must end after it starts.");
		}
		return new Period(start, stop);
	}

	private static EncounterStatus status(String value) {
		if (value == null) {
			return null;
		}
		try {
			return EncounterStatus.valueOf(value);
		}
		catch (IllegalArgumentException ex) {
			throw new RuleViolation("The status is not recognised.");
		}
	}

	private static int page(Integer size) {
		if (size == null) {
			return 50;
		}
		if (size < 1 || size > MAX_PAGE) {
			throw new RuleViolation("The page size must be 1 to " + MAX_PAGE + ".");
		}
		return size;
	}

	private static NotFound notFound() {
		return new NotFound("Encounter not found.");
	}
}
