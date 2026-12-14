package tz.healthcare.modules.appointment.application.service;

import java.time.Clock;
import java.time.Duration;
import java.time.Instant;
import java.util.List;
import java.util.Map;
import java.util.Set;
import java.util.UUID;

import org.springframework.boot.context.properties.EnableConfigurationProperties;
import org.springframework.stereotype.Service;
import org.springframework.transaction.annotation.Transactional;

import tz.healthcare.modules.appointment.application.dto.AppointmentDtos.AppointmentView;
import tz.healthcare.modules.appointment.application.dto.AppointmentDtos.BookCommand;
import tz.healthcare.modules.appointment.domain.enums.AppointmentStatus;
import tz.healthcare.modules.appointment.domain.model.Appointment;
import tz.healthcare.modules.appointment.domain.model.Slot;
import tz.healthcare.modules.appointment.domain.repository.AppointmentRepository;
import tz.healthcare.shared.audit.AuditEntry;
import tz.healthcare.shared.audit.AuditOutcome;
import tz.healthcare.shared.audit.AuditRecorder;
import tz.healthcare.shared.crypto.FieldCipher;
import tz.healthcare.shared.error.DomainExceptions.Conflict;
import tz.healthcare.shared.error.DomainExceptions.Forbidden;
import tz.healthcare.shared.error.DomainExceptions.NotFound;
import tz.healthcare.shared.error.DomainExceptions.RuleViolation;
import tz.healthcare.shared.idempotency.IdempotencyKey;
import tz.healthcare.shared.ports.FacilityDirectory;
import tz.healthcare.shared.ports.PatientDirectory;
import tz.healthcare.shared.ports.ProfessionalCatalogue;
import tz.healthcare.shared.security.AccessMatrix;
import tz.healthcare.shared.security.Actor;
import tz.healthcare.shared.security.CurrentActor;
import tz.healthcare.shared.security.Permission;

/**
 * Booking and the life of an appointment. Every transition is one conditional update followed by a history row and an
 * audit entry in the same request. Threat model: docs/security/PHASE3_APPOINTMENTS_THREAT_MODEL.md (D4 to D10).
 */
@Service
@EnableConfigurationProperties(AppointmentProperties.class)
public class AppointmentService {

	private static final int MAX_PAGE = 100;

	private final AppointmentRepository repository;
	private final ProviderAccess providers;
	private final PatientDirectory patients;
	private final FacilityDirectory facilities;
	private final ProfessionalCatalogue catalogue;
	private final AuditRecorder audit;
	private final FieldCipher cipher;
	private final AppointmentProperties properties;
	private final Clock clock = Clock.systemUTC();

	AppointmentService(AppointmentRepository repository, ProviderAccess providers, PatientDirectory patients,
			FacilityDirectory facilities, ProfessionalCatalogue catalogue, AuditRecorder audit, FieldCipher cipher,
			AppointmentProperties properties) {
		this.repository = repository;
		this.providers = providers;
		this.patients = patients;
		this.facilities = facilities;
		this.catalogue = catalogue;
		this.audit = audit;
		this.cipher = cipher;
		this.properties = properties;
	}

	// ---- patient ----

	/**
	 * Books a slot for the caller or for one of their dependants. The idempotency key is required: a retry after a
	 * timeout returns the first appointment and never a second one.
	 */
	@Transactional("appointmentsTx")
	public AppointmentView book(BookCommand c, String idempotencyKey) {
		Actor actor = CurrentActor.require();
		String key = IdempotencyKey.validate(idempotencyKey);
		if (key == null) {
			throw new RuleViolation("An Idempotency-Key header is required to book.");
		}
		if (c.slotId() == null) {
			throw new RuleViolation("The slot is required.");
		}
		var patient = requirePatient(actor);
		String requestHash = cipher.blindIndex("appointment.book|" + c.slotId() + "|" + c.dependantId());
		var prior = repository.findIdempotent(actor.userId(), key);
		if (prior.isPresent()) {
			IdempotencyKey.requireSameRequest(prior.get(), requestHash);
			return repository.find(prior.get().resourceId()).filter(a -> a.patientId().equals(patient.patientId()))
					.map(AppointmentView::of).orElseThrow(() -> new NotFound("Appointment not found."));
		}

		// Parallel bookings by one patient are serialised, so the limit below cannot be beaten by racing requests.
		repository.lockPatient(patient.patientId());
		Instant now = clock.instant();
		if (repository.countLiveFuture(patient.patientId(), now) >= properties.maxLivePerPatient()) {
			throw new RuleViolation("You already have the most upcoming appointments allowed.");
		}
		UUID subjectId = patient.patientId();
		String subjectPublicId = patient.publicId();
		String relationship = null;
		if (c.dependantId() != null) {
			var dependant = patients.findDependant(patient.patientId(), c.dependantId())
					.orElseThrow(() -> new NotFound("Dependant not found."));
			subjectId = dependant.dependantId();
			subjectPublicId = dependant.publicId();
			relationship = dependant.relationship();
		}

		// The slot row is locked until this transaction ends: two bookers, or a booker and a withdrawal, take turns.
		Slot slot = repository.lockSlot(c.slotId()).filter(s -> "OPEN".equals(s.status()))
				.filter(s -> !s.startsAt().isBefore(now.plus(Duration.ofMinutes(properties.minLeadMinutes()))))
				.orElseThrow(AppointmentService::slotGone);
		var provider = catalogue.findDiscoverable(List.of(slot.professionalId()), null).stream().findFirst()
				.orElseThrow(AppointmentService::slotGone);
		var facility = facilities.verifiedFacility(slot.facilityId())
				.filter(f -> facilities.isApprovedAffiliate(f.id(), slot.professionalId()))
				.filter(f -> f.services().getOrDefault(slot.family(), Set.of()).contains(slot.mode()))
				.orElseThrow(AppointmentService::slotGone);
		if (repository.hasLiveAppointment(slot.id())) {
			throw new Conflict("This slot is no longer available.");
		}

		Appointment appointment = new Appointment(UUID.randomUUID(), slot.id(), patient.patientId(), subjectId,
				subjectPublicId, relationship, slot.professionalId(), slot.facilityId(), provider.displayName(),
				facility.name(), facility.addressText(), slot.family(), slot.mode(), slot.startsAt(), slot.endsAt(),
				AppointmentStatus.PENDING_PROVIDER, null, now, now);
		repository.insert(appointment);
		repository.appendHistory(appointment.id(), null, AppointmentStatus.PENDING_PROVIDER, "PATIENT", actor.userId(),
				null, now);
		repository.storeIdempotent(actor.userId(), key, requestHash, appointment.id(), now);
		audit.record(AuditEntry.of("APPOINTMENT_BOOKED", AuditOutcome.SUCCESS, actor.userId(), "appointment",
				appointment.id().toString(), Map.of("mode", slot.mode().name())));
		return AppointmentView.of(appointment);
	}

	@Transactional(value = "appointmentsTx", readOnly = true)
	public List<AppointmentView> mine(String status, Instant from, Instant to, Integer size) {
		var patient = requirePatient(CurrentActor.require());
		Period p = period(from, to);
		return repository.findByPatient(patient.patientId(), status(status), p.from(), p.to(), page(size)).stream()
				.map(AppointmentView::of).toList();
	}

	@Transactional(value = "appointmentsTx", readOnly = true)
	public List<AppointmentView> assignedToMe(String status, Instant from, Instant to, Integer size) {
		var provider = providers.require(CurrentActor.require(), Permission.APPOINTMENT_MANAGE_ASSIGNED, false);
		Period p = period(from, to);
		return repository.findByProfessional(provider.professionalId(), status(status), p.from(), p.to(), page(size))
				.stream().map(AppointmentView::of).toList();
	}

	/** Visible to the patient who booked it and to the professional it is assigned to; to nobody else. */
	@Transactional(value = "appointmentsTx", readOnly = true)
	public AppointmentView get(UUID id) {
		Actor actor = CurrentActor.require();
		Appointment a = repository.find(id).orElseThrow(AppointmentService::notFound);
		if (partyOf(actor, a) == null) {
			throw notFound();
		}
		return AppointmentView.of(a);
	}

	// ---- patient or provider ----

	@Transactional("appointmentsTx")
	public AppointmentView cancel(UUID id) {
		Actor actor = CurrentActor.require();
		Appointment a = repository.find(id).orElseThrow(AppointmentService::notFound);
		Party party = partyOf(actor, a);
		if (party == null) {
			throw notFound();
		}
		if (a.status() == AppointmentStatus.CANCELLED) {
			return AppointmentView.of(a); // asking again changes nothing
		}
		Instant now = clock.instant();
		if (!a.startsAt().isAfter(now)) {
			throw new RuleViolation("The appointment has started and can no longer be cancelled.");
		}
		return move(a, AppointmentStatus.CANCELLED, party == Party.PATIENT ? "PATIENT_REQUEST" : "PROVIDER_REQUEST",
				party.kind, actor, "APPOINTMENT_CANCELLED");
	}

	// ---- provider ----

	@Transactional("appointmentsTx")
	public AppointmentView decide(UUID id, String decision) {
		Actor actor = CurrentActor.require();
		boolean accept = "ACCEPT".equals(decision);
		if (!accept && !"DECLINE".equals(decision)) {
			throw new RuleViolation("The decision must be ACCEPT or DECLINE.");
		}
		// Declining stays possible after a suspension, so patients are released; accepting needs a current professional.
		var provider = providers.require(actor, Permission.APPOINTMENT_MANAGE_ASSIGNED, accept);
		Appointment a = repository.find(id).filter(x -> x.professionalId().equals(provider.professionalId()))
				.orElseThrow(AppointmentService::notFound);
		Instant now = clock.instant();
		if (a.status() == AppointmentStatus.PENDING_PROVIDER && (!a.startsAt().isAfter(now)
				|| a.createdAt().plus(Duration.ofHours(properties.providerResponseHours())).isBefore(now))) {
			throw new RuleViolation("The request has expired.");
		}
		if (a.status() != AppointmentStatus.PENDING_PROVIDER) {
			throw new RuleViolation("The request has already been dealt with.");
		}
		if (accept) {
			return move(a, AppointmentStatus.CONFIRMED, null, "PROVIDER", actor, "APPOINTMENT_CONFIRMED");
		}
		return move(a, AppointmentStatus.CANCELLED, "PROVIDER_DECLINED", "PROVIDER", actor, "APPOINTMENT_DECLINED");
	}

	@Transactional("appointmentsTx")
	public AppointmentView recordOutcome(UUID id, String outcome) {
		Actor actor = CurrentActor.require();
		if (!"COMPLETED".equals(outcome) && !"NO_SHOW".equals(outcome)) {
			throw new RuleViolation("The outcome must be COMPLETED or NO_SHOW.");
		}
		var provider = providers.require(actor, Permission.APPOINTMENT_MANAGE_ASSIGNED, true);
		Appointment a = repository.find(id).filter(x -> x.professionalId().equals(provider.professionalId()))
				.orElseThrow(AppointmentService::notFound);
		if (a.status() != AppointmentStatus.CONFIRMED) {
			throw new RuleViolation("Only a confirmed appointment can be marked.");
		}
		if (a.startsAt().isAfter(clock.instant())) {
			throw new RuleViolation("The appointment has not started yet.");
		}
		AppointmentStatus to = AppointmentStatus.valueOf(outcome);
		return move(a, to, null, "PROVIDER", actor, "APPOINTMENT_" + outcome);
	}

	// ---- system ----

	/** Run on a timer. Safe to run on several instances at once: it is one conditional statement. */
	@Transactional("appointmentsTx")
	public int expireOverdue() {
		Instant now = clock.instant();
		int expired = repository.expireOverdue(now, now.minus(Duration.ofHours(properties.providerResponseHours())));
		if (expired > 0) {
			audit.record(AuditEntry.of("APPOINTMENT_EXPIRED", AuditOutcome.SUCCESS, null, "appointment", null,
					Map.of("count", String.valueOf(expired))));
		}
		return expired;
	}

	int sweepSeconds() {
		return properties.expirySweepSeconds();
	}

	// ---- helpers ----

	private enum Party {
		PATIENT("PATIENT"), PROVIDER("PROVIDER");

		final String kind;

		Party(String kind) {
			this.kind = kind;
		}
	}

	private Party partyOf(Actor actor, Appointment a) {
		var patient = patients.findByUser(actor.userId());
		if (patient.isPresent() && patient.get().patientId().equals(a.patientId())) {
			return Party.PATIENT;
		}
		try {
			var provider = providers.require(actor, Permission.APPOINTMENT_MANAGE_ASSIGNED, false);
			if (provider.professionalId().equals(a.professionalId())) {
				return Party.PROVIDER;
			}
		}
		catch (Forbidden notAProfessional) {
			// not a professional: not a party
		}
		return null;
	}

	private AppointmentView move(Appointment a, AppointmentStatus to, String reason, String actorKind, Actor actor,
			String auditAction) {
		Instant now = clock.instant();
		if (!repository.transition(a.id(), to.allowedFrom(), to, reason, now)) {
			throw new Conflict("The appointment changed. Reload and try again.");
		}
		repository.appendHistory(a.id(), a.status(), to, actorKind, actor.userId(), reason, now);
		audit.record(AuditEntry.of(auditAction, AuditOutcome.SUCCESS, actor.userId(), "appointment", a.id().toString(),
				Map.of()));
		return repository.find(a.id()).map(AppointmentView::of).orElseThrow(AppointmentService::notFound);
	}

	private PatientDirectory.PatientRef requirePatient(Actor actor) {
		if (!AccessMatrix.of("PATIENT").contains(Permission.BOOKING_MANAGE_OWN)) {
			throw new Forbidden("Access is denied.");
		}
		return patients.findByUser(actor.userId()).orElseThrow(() -> new Forbidden("Access is denied."));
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
		Instant start = from == null ? now.minus(Duration.ofDays(90)) : from;
		Instant stop = to == null ? now.plus(Duration.ofDays(365)) : to;
		if (!stop.isAfter(start)) {
			throw new RuleViolation("The period must end after it starts.");
		}
		return new Period(start, stop);
	}

	private static AppointmentStatus status(String value) {
		if (value == null) {
			return null;
		}
		try {
			return AppointmentStatus.valueOf(value);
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

	/** One answer for a slot that does not exist and one that cannot be booked, so ids cannot be probed. */
	private static NotFound slotGone() {
		return new NotFound("Slot not found.");
	}

	private static NotFound notFound() {
		return new NotFound("Appointment not found.");
	}
}
