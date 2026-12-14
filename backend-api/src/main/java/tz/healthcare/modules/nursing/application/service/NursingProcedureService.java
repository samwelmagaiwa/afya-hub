package tz.healthcare.modules.nursing.application.service;

import java.time.Clock;
import java.time.Instant;
import java.util.List;
import java.util.Map;
import java.util.UUID;

import org.springframework.stereotype.Service;
import org.springframework.transaction.annotation.Transactional;

import tz.healthcare.modules.nursing.application.dto.NursingDtos.RecordCommand;
import tz.healthcare.modules.nursing.application.dto.NursingDtos.RecordList;
import tz.healthcare.modules.nursing.application.dto.NursingDtos.RecordView;
import tz.healthcare.modules.nursing.domain.enums.ProcedureOutcome;
import tz.healthcare.modules.nursing.domain.model.ProcedureDefinition;
import tz.healthcare.modules.nursing.domain.model.ProcedureRecord;
import tz.healthcare.modules.nursing.domain.repository.ProcedureRepository;
import tz.healthcare.shared.audit.AuditEntry;
import tz.healthcare.shared.audit.AuditOutcome;
import tz.healthcare.shared.audit.AuditRecorder;
import tz.healthcare.shared.crypto.FieldCipher;
import tz.healthcare.shared.error.DomainExceptions.Forbidden;
import tz.healthcare.shared.error.DomainExceptions.NotFound;
import tz.healthcare.shared.error.DomainExceptions.RuleViolation;
import tz.healthcare.shared.idempotency.IdempotencyKey;
import tz.healthcare.shared.ports.EncounterDirectory;
import tz.healthcare.shared.ports.ProfessionalCatalogue;
import tz.healthcare.shared.ports.ProfessionalDirectory;
import tz.healthcare.shared.security.AccessMatrix;
import tz.healthcare.shared.security.Actor;
import tz.healthcare.shared.security.CurrentActor;
import tz.healthcare.shared.security.Permission;
import tz.healthcare.shared.validation.PlainText;

/**
 * Signed records of nursing procedures inside an encounter. Who may see an encounter is decided by the encounters
 * module (one place); this module adds only the nursing rules: the procedure, the checks and the nurse. Threat model:
 * docs/security/PHASE4B_THREAT_MODEL.md.
 */
@Service
public class NursingProcedureService {

	private static final int MAX_NOTE = 2000;
	private static final int MAX_RECORDS = 50;

	private final ProcedureRepository repository;
	private final EncounterDirectory encounters;
	private final ProfessionalDirectory professionals;
	private final ProfessionalCatalogue catalogue;
	private final AuditRecorder audit;
	private final FieldCipher cipher;
	private final Clock clock = Clock.systemUTC();

	NursingProcedureService(ProcedureRepository repository, EncounterDirectory encounters,
			ProfessionalDirectory professionals, ProfessionalCatalogue catalogue, AuditRecorder audit, FieldCipher cipher) {
		this.repository = repository;
		this.encounters = encounters;
		this.professionals = professionals;
		this.catalogue = catalogue;
		this.audit = audit;
		this.cipher = cipher;
	}

	/** Records the outcome of one procedure. The Idempotency-Key is required: a double tap must not write twice. */
	@Transactional("nursingTx")
	public RecordView record(UUID encounterId, RecordCommand c, String idempotencyKey) {
		Actor actor = CurrentActor.require();
		Nurse nurse = nurse(actor);
		String key = IdempotencyKey.validate(idempotencyKey);
		if (key == null) {
			throw new RuleViolation("An Idempotency-Key header is required.");
		}
		ProcedureOutcome outcome = outcome(c.outcome());
		String note = note(c.note(), outcome);
		String requestHash = cipher.blindIndex("nursing.record|" + encounterId + "|" + c.procedureCode() + "|" + outcome
				+ "|" + c.suitabilityChecked() + c.equipmentChecked() + c.prescriptionVerified() + c.patientItemsVerified()
				+ c.wasteDisposed() + c.instructionsGiven() + "|" + note);
		var prior = repository.findIdempotent(actor.userId(), key);
		if (prior.isPresent()) {
			IdempotencyKey.requireSameRequest(prior.get(), requestHash);
			return repository.findRecord(prior.get().resourceId()).filter(r -> r.encounterId().equals(encounterId))
					.map(this::view).orElseThrow(NursingProcedureService::notFound);
		}

		var access = encounters.find(actor, encounterId).filter(a -> a.responsibleProfessional())
				.filter(a -> a.encounter().professionalId().equals(nurse.professionalId()))
				.orElseThrow(NursingProcedureService::notFound);
		var encounter = access.encounter();
		if (!"IN_PROGRESS".equals(encounter.status())) {
			throw new RuleViolation("The consultation is completed. A procedure can no longer be recorded in it.");
		}
		if (!"NURSING".equals(encounter.family())) {
			throw new RuleViolation("This consultation is not a nursing service.");
		}
		ProcedureDefinition definition = repository.findPublishedByCode(c.procedureCode() == null ? "" : c.procedureCode())
				.orElseThrow(() -> new RuleViolation("This procedure is not available."));
		if (!definition.authorizedProfessions().contains(nurse.professionCode())) {
			throw new RuleViolation("Your profession is not authorised to perform this procedure.");
		}
		if (!definition.locationModes().contains(encounter.mode())) {
			throw new RuleViolation("This procedure cannot be delivered in this way.");
		}
		if (repository.records(encounterId).size() >= MAX_RECORDS) {
			throw new RuleViolation("This consultation already has the most procedure records allowed.");
		}
		if (outcome == ProcedureOutcome.PERFORMED) {
			requireChecks(definition, c);
		}
		Instant now = clock.instant();
		UUID id = UUID.randomUUID();
		boolean needsPatientItems = definition.items().stream().anyMatch(i -> i.responsible().equals("PATIENT"));
		ProcedureRecord record = new ProcedureRecord(id, encounterId, definition.id(), definition.code(),
				definition.version(), nurse.professionalId(), nurse.displayName(), outcome, c.suitabilityChecked(),
				c.equipmentChecked(), definition.requiresPrescription() || definition.requiresReferral() ? c.prescriptionVerified() : null,
				needsPatientItems ? c.patientItemsVerified() : null, c.wasteDisposed(), c.instructionsGiven(),
				cipher.encrypt(note, context(id)), now);
		repository.insertRecord(record);
		repository.storeIdempotent(actor.userId(), key, requestHash, id, now);
		audit.record(AuditEntry.of("NURSING_PROCEDURE_RECORDED", AuditOutcome.SUCCESS, actor.userId(), "encounter",
				encounterId.toString(), Map.of("procedure", definition.code(), "version", String.valueOf(definition.version()),
						"outcome", outcome.name())));
		return view(record, note);
	}

	/** The records of an encounter, for its responsible professional or the patient it is about. Audited first. */
	@Transactional(value = "nursingTx", readOnly = true)
	public RecordList records(UUID encounterId) {
		Actor actor = CurrentActor.require();
		var access = encounters.find(actor, encounterId).orElseThrow(NursingProcedureService::notFound);
		List<RecordView> items = repository.records(encounterId).stream().map(this::view).toList();
		audit.record(AuditEntry.of("NURSING_PROCEDURE_READ", AuditOutcome.SUCCESS, actor.userId(), "encounter",
				encounterId.toString(), Map.of("reader", access.responsibleProfessional() ? "PROVIDER" : "PATIENT",
						"count", String.valueOf(items.size()))));
		return new RecordList(items);
	}

	// ---- rules ----

	/** A procedure is only "performed" when the nurse attests to every check that applies to it (D5). */
	private static void requireChecks(ProcedureDefinition d, RecordCommand c) {
		String advice = " Record it as declined or escalated instead.";
		if (!c.suitabilityChecked()) {
			throw new RuleViolation("The patient's suitability must be checked before the procedure." + advice);
		}
		if (!c.equipmentChecked()) {
			throw new RuleViolation("The equipment and consumables must be checked before the procedure." + advice);
		}
		if ((d.requiresPrescription() || d.requiresReferral()) && !Boolean.TRUE.equals(c.prescriptionVerified())) {
			throw new RuleViolation("The prescription or referral must be verified for this procedure." + advice);
		}
		if (d.items().stream().anyMatch(i -> i.responsible().equals("PATIENT")) && !Boolean.TRUE.equals(c.patientItemsVerified())) {
			throw new RuleViolation("The items the patient supplies must be verified." + advice);
		}
		if (!c.wasteDisposed()) {
			throw new RuleViolation("Waste and sharps must be disposed of as the procedure requires.");
		}
		if (!c.instructionsGiven()) {
			throw new RuleViolation("The post-procedure instructions must be given to the patient.");
		}
	}

	private record Nurse(UUID professionalId, String displayName, String professionCode) {
	}

	/** The caller must be a verified, current professional whose profession may perform nursing procedures. */
	private Nurse nurse(Actor actor) {
		var ref = professionals.findByUser(actor.userId()).orElseThrow(NursingProcedureService::denied);
		var current = catalogue.findDiscoverable(List.of(ref.professionalId()), null).stream().findFirst()
				.orElseThrow(NursingProcedureService::denied);
		if (!AccessMatrix.of("PROFESSION:" + current.professionCode()).contains(Permission.NURSING_PROCEDURE_PERFORM)) {
			throw denied();
		}
		return new Nurse(current.professionalId(), current.displayName(), current.professionCode());
	}

	private static ProcedureOutcome outcome(String value) {
		try {
			return ProcedureOutcome.valueOf(value);
		}
		catch (IllegalArgumentException | NullPointerException ex) {
			throw new RuleViolation("The outcome is not recognised.");
		}
	}

	/** Declining or escalating needs a reason: the next person must know why the patient was not treated. */
	private static String note(String value, ProcedureOutcome outcome) {
		String text = value == null || value.isBlank() ? "" : PlainText.checkClinical(value.strip());
		if (text.length() > MAX_NOTE) {
			throw new RuleViolation("The note can be at most " + MAX_NOTE + " characters.");
		}
		if (outcome != ProcedureOutcome.PERFORMED && text.isEmpty()) {
			throw new RuleViolation("Say why the procedure was declined or escalated.");
		}
		return text;
	}

	private RecordView view(ProcedureRecord r) {
		return view(r, cipher.decrypt(r.noteEnc(), context(r.id())));
	}

	private static RecordView view(ProcedureRecord r, String note) {
		return new RecordView(r.id(), r.definitionCode(), r.definitionVersion(), r.outcome().name(),
				r.suitabilityChecked(), r.equipmentChecked(), r.prescriptionVerified(), r.patientItemsVerified(),
				r.wasteDisposed(), r.instructionsGiven(), note, r.authorName(), r.signedAt());
	}

	/** Binds the ciphertext to its record, so it cannot be copied to another row and still be read. */
	private static String context(UUID recordId) {
		return "nursing-procedure|" + recordId;
	}

	private static Forbidden denied() {
		return new Forbidden("Access is denied.");
	}

	private static NotFound notFound() {
		return new NotFound("Consultation not found.");
	}
}
