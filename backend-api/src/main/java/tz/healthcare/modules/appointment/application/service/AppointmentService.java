package tz.healthcare.modules.appointment.application.service;

import java.time.Clock;
import java.time.Duration;
import java.time.Instant;
import java.util.List;
import java.util.Map;
import java.util.Optional;
import java.util.Set;
import java.util.UUID;

import org.springframework.boot.context.properties.EnableConfigurationProperties;
import org.springframework.stereotype.Service;
import org.springframework.transaction.annotation.Transactional;

import tz.healthcare.modules.appointment.application.dto.AppointmentDtos.AppointmentView;
import tz.healthcare.modules.appointment.application.dto.AppointmentDtos.BookCommand;
import tz.healthcare.modules.appointment.application.dto.AppointmentDtos.FacilityAppointmentView;
import tz.healthcare.modules.appointment.application.dto.AppointmentDtos.RescheduleCommand;
import tz.healthcare.modules.appointment.domain.enums.AppointmentStatus;
import tz.healthcare.modules.appointment.domain.model.Appointment;
import tz.healthcare.modules.appointment.domain.model.Price;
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
import tz.healthcare.shared.model.NotificationKind;
import tz.healthcare.shared.model.ServiceMode;
import tz.healthcare.shared.ports.FacilityDirectory;
import tz.healthcare.shared.ports.PatientDirectory;
import tz.healthcare.shared.ports.ProfessionalCatalogue;
import tz.healthcare.shared.security.AccessMatrix;
import tz.healthcare.shared.security.Actor;
import tz.healthcare.shared.security.CurrentActor;
import tz.healthcare.shared.security.Permission;
import tz.healthcare.shared.validation.PlainText;

/**
 * Booking and the life of an appointment. Every transition is one conditional update followed by a history row, an audit
 * entry and, where someone needs to know, an outbox row, all in the same transaction. Threat models:
 * docs/security/PHASE3_APPOINTMENTS_THREAT_MODEL.md (D4 to D10) and PHASE3B_THREAT_MODEL.md.
 */
@Service
@EnableConfigurationProperties(AppointmentProperties.class)
public class AppointmentService {

	private static final int MAX_PAGE = 100;
	private static final Duration LONGEST_FACILITY_VIEW = Duration.ofDays(7);
	private static final Set<AppointmentStatus> RESCHEDULABLE = Set.of(AppointmentStatus.PENDING_PROVIDER,
			AppointmentStatus.CONFIRMED, AppointmentStatus.RESCHEDULE_REQUESTED);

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
	 * timeout returns the first appointment and never a second one. A home visit also needs the patient to acknowledge
	 * the equipment arrangement they were shown and to give the visit address.
	 */
	@Transactional("appointmentsTx")
	public AppointmentView book(BookCommand c, String idempotencyKey) {
		Actor actor = CurrentActor.require();
		String key = requireKey(idempotencyKey);
		if (c.slotId() == null) {
			throw new RuleViolation("The slot is required.");
		}
		String address = checkedAddress(c.visitAddress());
		var patient = requirePatient(actor);
		String requestHash = cipher.blindIndex("appointment.book|" + c.slotId() + "|" + c.dependantId() + "|"
				+ c.acknowledgedEquipment() + "|" + address + "|" + c.acknowledgedTotalAmount());
		var prior = repository.findIdempotent(actor.userId(), key);
		if (prior.isPresent()) {
			return replay(prior.get(), requestHash, patient.patientId());
		}

		// Parallel bookings by one patient are serialised, so the limit below cannot be beaten by racing requests.
		repository.lockPatient(patient.patientId());
		Instant now = clock.instant();
		requireRoom(patient.patientId(), now);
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
		Slot slot = bookableSlot(c.slotId(), now);
		var offer = offer(slot);
		requireDisclosure(slot, c.acknowledgedEquipment(), address != null);
		requirePriceSeen(slot.price(), c.acknowledgedTotalAmount());

		UUID id = UUID.randomUUID();
		Appointment appointment = new Appointment(id, slot.id(), patient.patientId(), subjectId, subjectPublicId,
				relationship, slot.professionalId(), slot.facilityId(), offer.providerName(), offer.facility().name(),
				offer.facility().addressText(), slot.family(), slot.mode(), slot.startsAt(), slot.endsAt(),
				AppointmentStatus.PENDING_PROVIDER, null, now, now, actor.userId(), slot.professionalUserId(),
				slot.equipmentModel(), encrypt(address, id), null, 0, slot.price(), null);
		repository.insert(appointment);
		repository.appendHistory(id, null, AppointmentStatus.PENDING_PROVIDER, "PATIENT", actor.userId(), null, now);
		repository.storeIdempotent(actor.userId(), key, requestHash, id, now);
		repository.enqueue(slot.professionalUserId(), NotificationKind.APPOINTMENT_REQUESTED, id, now);
		audit.record(AuditEntry.of("APPOINTMENT_BOOKED", AuditOutcome.SUCCESS, actor.userId(), "appointment",
				id.toString(), Map.of("mode", slot.mode().name())));
		return view(appointment);
	}

	/**
	 * Moves an appointment to another slot of the same provider, in one transaction: either the new request exists and
	 * the old one is cancelled, or nothing changed. The new request goes back to the provider for approval.
	 */
	@Transactional("appointmentsTx")
	public AppointmentView reschedule(UUID id, RescheduleCommand c, String idempotencyKey) {
		Actor actor = CurrentActor.require();
		String key = requireKey(idempotencyKey);
		if (c.slotId() == null) {
			throw new RuleViolation("The slot is required.");
		}
		var patient = requirePatient(actor);
		String requestHash = cipher.blindIndex("appointment.reschedule|" + id + "|" + c.slotId() + "|"
				+ c.acknowledgedEquipment());
		var prior = repository.findIdempotent(actor.userId(), key);
		if (prior.isPresent()) {
			return replay(prior.get(), requestHash, patient.patientId());
		}

		// The patient lock comes first so the old appointment is read as it is after any competing request finished.
		repository.lockPatient(patient.patientId());
		Instant now = clock.instant();
		Appointment old = repository.find(id).filter(a -> a.patientId().equals(patient.patientId()))
				.orElseThrow(AppointmentService::notFound);
		if (!RESCHEDULABLE.contains(old.status()) || !old.startsAt().isAfter(now)) {
			throw new RuleViolation("This appointment can no longer be moved.");
		}
		if (old.rescheduleCount() >= 3) {
			throw new RuleViolation("This appointment has been moved the most times allowed. Cancel it and book again.");
		}
		Slot slot = bookableSlot(c.slotId(), now);
		if (!slot.professionalId().equals(old.professionalId()) || slot.family() != old.family()
				|| slot.mode() != old.mode()) {
			throw new RuleViolation("You can only move to another time with the same provider and service.");
		}
		if (!old.price().isFree() || !slot.price().isFree()) {
			throw new RuleViolation("A priced appointment cannot be moved yet. Cancel it and book again.");
		}
		var offer = offer(slot);
		requireDisclosure(slot, c.acknowledgedEquipment(), old.visitAddressEnc() != null);

		// The old one goes first: the database would otherwise refuse the new one for overlapping it.
		if (!repository.transition(old.id(), AppointmentStatus.CANCELLED.allowedFrom(), AppointmentStatus.CANCELLED,
				"PATIENT_RESCHEDULE", now)) {
			throw new Conflict("The appointment changed. Reload and try again.");
		}
		repository.appendHistory(old.id(), old.status(), AppointmentStatus.CANCELLED, "PATIENT", actor.userId(),
				"PATIENT_RESCHEDULE", now);
		UUID newId = UUID.randomUUID();
		String carriedAddress = old.visitAddressEnc() == null ? null
				: cipher.decrypt(old.visitAddressEnc(), addressContext(old.id()));
		Appointment moved = new Appointment(newId, slot.id(), old.patientId(), old.subjectId(), old.subjectPublicId(),
				old.subjectRelationship(), slot.professionalId(), slot.facilityId(), offer.providerName(),
				offer.facility().name(), offer.facility().addressText(), slot.family(), slot.mode(), slot.startsAt(),
				slot.endsAt(), AppointmentStatus.PENDING_PROVIDER, null, now, now, actor.userId(),
				slot.professionalUserId(), slot.equipmentModel(), encrypt(carriedAddress, newId), old.id(),
				old.rescheduleCount() + 1, slot.price(), null);
		repository.insert(moved);
		repository.appendHistory(newId, null, AppointmentStatus.PENDING_PROVIDER, "PATIENT", actor.userId(), null, now);
		repository.storeIdempotent(actor.userId(), key, requestHash, newId, now);
		repository.enqueue(slot.professionalUserId(), NotificationKind.APPOINTMENT_RESCHEDULED, newId, now);
		audit.record(AuditEntry.of("APPOINTMENT_RESCHEDULED", AuditOutcome.SUCCESS, actor.userId(), "appointment",
				newId.toString(), Map.of()));
		return view(moved);
	}

	@Transactional(value = "appointmentsTx", readOnly = true)
	public List<AppointmentView> mine(String status, Instant from, Instant to, Integer size) {
		var patient = requirePatient(CurrentActor.require());
		Period p = period(from, to, null);
		return repository.findByPatient(patient.patientId(), status(status), p.from(), p.to(), page(size)).stream()
				.map(this::view).toList();
	}

	@Transactional(value = "appointmentsTx", readOnly = true)
	public List<AppointmentView> assignedToMe(String status, Instant from, Instant to, Integer size) {
		var provider = providers.require(CurrentActor.require(), Permission.APPOINTMENT_MANAGE_ASSIGNED, false);
		Period p = period(from, to, null);
		return repository.findByProfessional(provider.professionalId(), status(status), p.from(), p.to(), page(size))
				.stream().map(this::view).toList();
	}

	/** Visible to the patient who booked it and to the professional it is assigned to; to nobody else. */
	@Transactional(value = "appointmentsTx", readOnly = true)
	public AppointmentView get(UUID id) {
		Actor actor = CurrentActor.require();
		Appointment a = repository.find(id).orElseThrow(AppointmentService::notFound);
		if (partyOf(actor, a) == null) {
			throw notFound();
		}
		return view(a);
	}

	// ---- patient or provider ----

	/**
	 * Either party, before it starts. A patient who cancels close to the start is recorded as a late cancellation and is
	 * never refused: the record is for a later fee policy, and nobody is kept in a slot they cannot use.
	 */
	@Transactional("appointmentsTx")
	public AppointmentView cancel(UUID id) {
		Actor actor = CurrentActor.require();
		Appointment a = repository.find(id).orElseThrow(AppointmentService::notFound);
		Party party = partyOf(actor, a);
		if (party == null) {
			throw notFound();
		}
		if (a.status() == AppointmentStatus.CANCELLED) {
			return view(a); // asking again changes nothing
		}
		Instant now = clock.instant();
		if (!a.startsAt().isAfter(now)) {
			throw new RuleViolation("The appointment has started and can no longer be cancelled.");
		}
		if (!AppointmentStatus.CANCELLED.allowedFrom().contains(a.status())) {
			throw new RuleViolation("The appointment cannot be cancelled in its current state.");
		}
		String reason = party == Party.PROVIDER ? "PROVIDER_REQUEST"
				: a.startsAt().isBefore(now.plus(Duration.ofMinutes(properties.lateCancelMinutes()))) ? "PATIENT_LATE_CANCEL"
						: "PATIENT_REQUEST";
		AppointmentView done = move(a, AppointmentStatus.CANCELLED, reason, party.kind, actor, "APPOINTMENT_CANCELLED");
		repository.enqueue(party == Party.PATIENT ? a.providerUserId() : a.patientUserId(),
				NotificationKind.APPOINTMENT_CANCELLED, a.id(), now);
		return done;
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
		boolean toPay = accept && !a.price().isFree();
		AppointmentView done;
		if (toPay) {
			// A priced appointment is held, not confirmed, until a verified payment arrives or the time runs out.
			Instant due = now.plus(Duration.ofHours(properties.paymentWindowHours()));
			due = due.isAfter(a.startsAt()) ? a.startsAt() : due;
			done = move(a, AppointmentStatus.AWAITING_PAYMENT, null, "PROVIDER", actor, "APPOINTMENT_PAYMENT_REQUESTED", due);
		}
		else {
			done = accept ? move(a, AppointmentStatus.CONFIRMED, null, "PROVIDER", actor, "APPOINTMENT_CONFIRMED")
					: move(a, AppointmentStatus.CANCELLED, "PROVIDER_DECLINED", "PROVIDER", actor, "APPOINTMENT_DECLINED");
		}
		repository.enqueue(a.patientUserId(), toPay ? NotificationKind.APPOINTMENT_PAYMENT_REQUIRED
				: accept ? NotificationKind.APPOINTMENT_CONFIRMED : NotificationKind.APPOINTMENT_DECLINED, a.id(), now);
		return done;
	}

	/** The provider asks the patient to choose another time. The slot stays held until the patient acts or it expires. */
	@Transactional("appointmentsTx")
	public AppointmentView requestReschedule(UUID id) {
		Actor actor = CurrentActor.require();
		var provider = providers.require(actor, Permission.APPOINTMENT_MANAGE_ASSIGNED, true);
		Appointment a = repository.find(id).filter(x -> x.professionalId().equals(provider.professionalId()))
				.orElseThrow(AppointmentService::notFound);
		Instant now = clock.instant();
		if (!AppointmentStatus.RESCHEDULE_REQUESTED.allowedFrom().contains(a.status()) || !a.startsAt().isAfter(now)) {
			throw new RuleViolation("A new time cannot be requested for this appointment.");
		}
		AppointmentView done = move(a, AppointmentStatus.RESCHEDULE_REQUESTED, "PROVIDER_REQUEST", "PROVIDER", actor,
				"APPOINTMENT_RESCHEDULE_REQUESTED");
		repository.enqueue(a.patientUserId(), NotificationKind.APPOINTMENT_RESCHEDULE_REQUESTED, a.id(), now);
		return done;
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
		AppointmentStatus to = AppointmentStatus.valueOf(outcome);
		if (a.status() == AppointmentStatus.IN_PROGRESS) {
			throw new RuleViolation("The consultation is in progress. Complete it to finish the appointment.");
		}
		boolean patientArrived = to == AppointmentStatus.NO_SHOW && a.status() == AppointmentStatus.CHECKED_IN
				&& a.mode() != ServiceMode.HOME_VISIT;
		if (!to.allowedFrom().contains(a.status()) || patientArrived) {
			throw new RuleViolation(patientArrived
					? "A patient who arrived was checked in and cannot be marked as a no-show."
					: "This appointment cannot be marked that way.");
		}
		if (a.startsAt().isAfter(clock.instant())) {
			throw new RuleViolation("The appointment has not started yet.");
		}
		return move(a, to, null, "PROVIDER", actor, "APPOINTMENT_" + outcome);
	}

	// ---- facility ----

	/**
	 * Checks a patient in for a visit at the facility. Done by an active member of the appointment's facility who may
	 * check people in, or by the assigned provider; never by the patient. Anyone else gets "not found".
	 */
	@Transactional("appointmentsTx")
	public AppointmentView checkIn(UUID id) {
		Actor actor = CurrentActor.require();
		Appointment a = repository.find(id).orElseThrow(AppointmentService::notFound);
		String by = checkInParty(actor, a);
		if (by == null) {
			throw notFound();
		}
		Instant now = clock.instant();
		if (a.mode() != ServiceMode.FACILITY) {
			throw new RuleViolation("Only a visit at the facility can be checked in.");
		}
		if (a.status() != AppointmentStatus.CONFIRMED) {
			throw new RuleViolation("Only a confirmed appointment can be checked in.");
		}
		if (now.isBefore(a.startsAt().minus(Duration.ofMinutes(properties.checkInEarlyMinutes())))
				|| !now.isBefore(a.endsAt())) {
			throw new RuleViolation("Check-in opens " + properties.checkInEarlyMinutes()
					+ " minutes before the start and closes at the end.");
		}
		if (facilities.verifiedFacility(a.facilityId()).isEmpty()) {
			throw new RuleViolation("The facility cannot check patients in now.");
		}
		AppointmentView done = move(a, AppointmentStatus.CHECKED_IN, null, by, actor, "APPOINTMENT_CHECKED_IN");
		if ("FACILITY".equals(by)) {
			repository.enqueue(a.providerUserId(), NotificationKind.APPOINTMENT_CHECKED_IN, a.id(), now);
		}
		return done;
	}

	/**
	 * The assigned professional records that they have arrived at the patient's home. Home visits only, from the
	 * check-in window before the start until the same window after the end. The arrival is the provider's own statement:
	 * no location is taken (docs/security/PHASE4D_THREAT_MODEL.md D1 to D3). The patient is told once, without details.
	 */
	@Transactional("appointmentsTx")
	public AppointmentView recordArrival(UUID id) {
		Actor actor = CurrentActor.require();
		var provider = providers.require(actor, Permission.APPOINTMENT_MANAGE_ASSIGNED, true);
		Appointment a = repository.find(id).filter(x -> x.professionalId().equals(provider.professionalId()))
				.orElseThrow(AppointmentService::notFound);
		Instant now = clock.instant();
		if (a.mode() != ServiceMode.HOME_VISIT) {
			throw new RuleViolation("Only a home visit records an arrival.");
		}
		if (a.status() != AppointmentStatus.CONFIRMED) {
			throw new RuleViolation("Only a confirmed appointment can record an arrival.");
		}
		Duration window = Duration.ofMinutes(properties.checkInEarlyMinutes());
		if (now.isBefore(a.startsAt().minus(window)) || !now.isBefore(a.endsAt().plus(window))) {
			throw new RuleViolation("Arrival can be recorded from " + properties.checkInEarlyMinutes()
					+ " minutes before the start until " + properties.checkInEarlyMinutes() + " minutes after the end.");
		}
		AppointmentView done = move(a, AppointmentStatus.CHECKED_IN, null, "PROVIDER", actor, "APPOINTMENT_PROVIDER_ARRIVED");
		repository.enqueue(a.patientUserId(), NotificationKind.APPOINTMENT_PROVIDER_ARRIVED, a.id(), now);
		return done;
	}

	/** A facility's appointments for its own staff. A caller who is not a member is told the facility is not found. */
	@Transactional(value = "appointmentsTx", readOnly = true)
	public List<FacilityAppointmentView> forFacility(UUID facilityId, String status, Instant from, Instant to,
			Integer size) {
		Actor actor = CurrentActor.require();
		facilities.activeMemberRole(facilityId, actor.userId())
				.filter(role -> AccessMatrix.of("FACILITY:" + role).contains(Permission.FACILITY_CHECK_IN))
				.orElseThrow(() -> new NotFound("Facility not found."));
		Instant now = clock.instant();
		Period p = period(from == null ? now.minus(Duration.ofHours(6)) : from,
				to == null ? now.plus(Duration.ofHours(24)) : to, LONGEST_FACILITY_VIEW);
		return repository.findByFacility(facilityId, status(status), p.from(), p.to(), page(size)).stream()
				.map(FacilityAppointmentView::of).toList();
	}

	// ---- system ----

	/** Run on a timer. Safe to run on several instances at once: each statement is conditional. */
	@Transactional("appointmentsTx")
	public int expireOverdue() {
		Instant now = clock.instant();
		int expired = repository.expireOverdue(now, now.minus(Duration.ofHours(properties.providerResponseHours())),
				now.minus(Duration.ofHours(properties.patientRescheduleHours())));
		if (expired > 0) {
			audit.record(AuditEntry.of("APPOINTMENT_EXPIRED", AuditOutcome.SUCCESS, null, "appointment", null,
					Map.of("count", String.valueOf(expired))));
		}
		return expired;
	}

	/** One reminder per confirmed appointment, queued when it comes within the reminder period. */
	@Transactional("appointmentsTx")
	public int queueReminders() {
		Instant now = clock.instant();
		return repository.queueReminders(now, now.plus(Duration.ofHours(properties.reminderHours())));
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

	/** "PROVIDER" or "FACILITY" if the caller may check this appointment in, else null. */
	private String checkInParty(Actor actor, Appointment a) {
		try {
			var provider = providers.require(actor, Permission.APPOINTMENT_MANAGE_ASSIGNED, true);
			if (provider.professionalId().equals(a.professionalId())) {
				return "PROVIDER";
			}
		}
		catch (Forbidden notAProvider) {
			// not a current professional: try as facility staff
		}
		Optional<String> role = facilities.activeMemberRole(a.facilityId(), actor.userId());
		return role.filter(r -> AccessMatrix.of("FACILITY:" + r).contains(Permission.FACILITY_CHECK_IN)).isPresent()
				? "FACILITY" : null;
	}

	private AppointmentView move(Appointment a, AppointmentStatus to, String reason, String actorKind, Actor actor,
			String auditAction) {
		return move(a, to, reason, actorKind, actor, auditAction, null);
	}

	private AppointmentView move(Appointment a, AppointmentStatus to, String reason, String actorKind, Actor actor,
			String auditAction, Instant paymentDueAt) {
		Instant now = clock.instant();
		if (!repository.transition(a.id(), to.allowedFrom(), to, reason, now, paymentDueAt)) {
			throw new Conflict("The appointment changed. Reload and try again.");
		}
		repository.appendHistory(a.id(), a.status(), to, actorKind, actor.userId(), reason, now);
		audit.record(AuditEntry.of(auditAction, AuditOutcome.SUCCESS, actor.userId(), "appointment", a.id().toString(),
				Map.of()));
		return repository.find(a.id()).map(this::view).orElseThrow(AppointmentService::notFound);
	}

	/** The appointment as its parties see it; the address is decrypted here and nowhere else. */
	private AppointmentView view(Appointment a) {
		String address = a.visitAddressEnc() == null ? null : cipher.decrypt(a.visitAddressEnc(), addressContext(a.id()));
		return AppointmentView.of(a, address);
	}

	private AppointmentView replay(IdempotencyKey.Stored prior, String requestHash, UUID patientId) {
		IdempotencyKey.requireSameRequest(prior, requestHash);
		return repository.find(prior.resourceId()).filter(a -> a.patientId().equals(patientId)).map(this::view)
				.orElseThrow(() -> new NotFound("Appointment not found."));
	}

	/**
	 * The patient must have been shown the total: a priced slot is booked only with its exact total (a slot's price
	 * cannot change, so a mismatch means the client did not show the real one). A free slot needs no figure.
	 */
	private static void requirePriceSeen(Price price, Long acknowledgedTotal) {
		if (acknowledgedTotal == null ? !price.isFree() : acknowledgedTotal != price.total()) {
			throw new RuleViolation(price.isFree() ? "This visit is free; do not send a total."
					: "Confirm the total price shown for this visit (" + price.total() + " " + Price.CURRENCY + ").");
		}
	}

	private static String requireKey(String idempotencyKey) {
		String key = IdempotencyKey.validate(idempotencyKey);
		if (key == null) {
			throw new RuleViolation("An Idempotency-Key header is required.");
		}
		return key;
	}

	private void requireRoom(UUID patientId, Instant now) {
		if (repository.countLiveFuture(patientId, now) >= properties.maxLivePerPatient()) {
			throw new RuleViolation("You already have the most upcoming appointments allowed.");
		}
	}

	/** Locks the slot and returns it if it can be booked now; one answer for every reason it cannot. */
	private Slot bookableSlot(UUID slotId, Instant now) {
		Slot slot = repository.lockSlot(slotId).filter(s -> "OPEN".equals(s.status()))
				.filter(s -> !s.startsAt().isBefore(now.plus(Duration.ofMinutes(properties.minLeadMinutes()))))
				.orElseThrow(AppointmentService::slotGone);
		if (repository.hasLiveAppointment(slot.id())) {
			throw new Conflict("This slot is no longer available.");
		}
		return slot;
	}

	private record Offer(String providerName, FacilityDirectory.VerifiedFacility facility) {
	}

	/** The provider and facility must still be verified, affiliated and offering this service at booking time. */
	private Offer offer(Slot slot) {
		var provider = catalogue.findDiscoverable(List.of(slot.professionalId()), null).stream().findFirst()
				.orElseThrow(AppointmentService::slotGone);
		var facility = facilities.verifiedFacility(slot.facilityId())
				.filter(f -> facilities.isApprovedAffiliate(f.id(), slot.professionalId()))
				.filter(f -> f.services().getOrDefault(slot.family(), Set.of()).contains(slot.mode()))
				.orElseThrow(AppointmentService::slotGone);
		return new Offer(provider.displayName(), facility);
	}

	/**
	 * A home visit is booked only by someone who has seen who supplies the equipment (it must match the slot as it is now)
	 * and who has said where to come. Any other visit takes neither.
	 */
	private static void requireDisclosure(Slot slot, String acknowledged, boolean hasAddress) {
		if (slot.mode() == ServiceMode.HOME_VISIT) {
			if (acknowledged == null || !acknowledged.equals(slot.equipmentModel())) {
				throw new RuleViolation("Confirm the equipment arrangement shown for this visit.");
			}
			if (!hasAddress) {
				throw new RuleViolation("A visit address is required for a home visit.");
			}
		}
		else if (acknowledged != null || hasAddress) {
			throw new RuleViolation("An equipment acknowledgement and a visit address apply to home visits only.");
		}
	}

	/** Free text that is stored and shown to another person: no markup or control characters, 10 to 200 characters. */
	private static String checkedAddress(String address) {
		if (address == null) {
			return null;
		}
		String text = PlainText.check(address.strip());
		if (text.length() < 10 || text.length() > 200) {
			throw new RuleViolation("The visit address must be 10 to 200 characters.");
		}
		return text;
	}

	private String encrypt(String address, UUID appointmentId) {
		return address == null ? null : cipher.encrypt(address, addressContext(appointmentId));
	}

	/** Binds the ciphertext to its appointment, so it cannot be copied to another row and still read. */
	private static String addressContext(UUID appointmentId) {
		return "appointment.visit-address|" + appointmentId;
	}

	private PatientDirectory.PatientRef requirePatient(Actor actor) {
		if (!AccessMatrix.of("PATIENT").contains(Permission.BOOKING_MANAGE_OWN)) {
			throw new Forbidden("Access is denied.");
		}
		return patients.findByUser(actor.userId()).orElseThrow(() -> new Forbidden("Access is denied."));
	}

	private record Period(Instant from, Instant to) {
	}

	private Period period(Instant from, Instant to, Duration longest) {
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
		if (longest != null && Duration.between(start, stop).compareTo(longest) > 0) {
			throw new RuleViolation("The period can cover at most " + longest.toDays() + " days.");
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
