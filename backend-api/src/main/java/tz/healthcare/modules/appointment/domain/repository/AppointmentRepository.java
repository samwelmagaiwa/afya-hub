package tz.healthcare.modules.appointment.domain.repository;

import java.time.Instant;
import java.util.List;
import java.util.Optional;
import java.util.UUID;

import tz.healthcare.modules.appointment.domain.enums.AppointmentStatus;
import tz.healthcare.modules.appointment.domain.model.Appointment;
import tz.healthcare.modules.appointment.domain.model.Slot;
import tz.healthcare.shared.idempotency.IdempotencyKey;
import tz.healthcare.shared.model.NotificationKind;
import tz.healthcare.shared.model.ServiceMode;

/** Outbound port for slots and appointments. Every lookup that serves a caller is keyed by that caller's own ids. */
public interface AppointmentRepository {

	Optional<IdempotencyKey.Stored> findIdempotent(UUID userId, String key);

	/** Throws a conflict if a concurrent request stored the same key first. */
	void storeIdempotent(UUID userId, String key, String requestHash, UUID resourceId, Instant at);

	// ---- slots ----

	/** All or none. Throws a conflict if any slot overlaps one the professional already has. */
	void insertSlots(List<Slot> slots);

	long countOpenFuture(UUID professionalId, Instant now);

	/** The professional's own slots in a period, each with whether a live appointment holds it. */
	List<SlotRow> findProviderSlots(UUID professionalId, Instant from, Instant to, int limit);

	/** Open slots with no live appointment, for one professional, optionally at one facility and in one mode. */
	List<Slot> findOpenSlots(UUID professionalId, UUID facilityId, ServiceMode mode, Instant from, Instant to,
			int limit);

	/** Row-locks the slot until the transaction ends, so bookings and withdrawals of it are serialised. */
	Optional<Slot> lockSlot(UUID slotId);

	boolean hasLiveAppointment(UUID slotId);

	/** True if the slot was open, belonged to the professional and held no live appointment. */
	boolean withdrawSlot(UUID slotId, UUID professionalId);

	// ---- appointments ----

	/** Serialises one patient's bookings so the limit on live appointments cannot be beaten by parallel requests. */
	void lockPatient(UUID patientId);

	long countLiveFuture(UUID patientId, Instant now);

	/** Throws a conflict if the slot is taken or the subject already holds an overlapping appointment. */
	void insert(Appointment appointment);

	Optional<Appointment> find(UUID id);

	List<Appointment> findByPatient(UUID patientId, AppointmentStatus status, Instant from, Instant to, int limit);

	List<Appointment> findByProfessional(UUID professionalId, AppointmentStatus status, Instant from, Instant to,
			int limit);

	/** A facility's appointments in a period, for its staff. */
	List<Appointment> findByFacility(UUID facilityId, AppointmentStatus status, Instant from, Instant to, int limit);

	/**
	 * Moves the appointment only if it is in one of the given states now; false if it was not. Moving to a final state
	 * also erases the visit address in the same statement.
	 */
	boolean transition(UUID id, java.util.Set<AppointmentStatus> from, AppointmentStatus to, String reason, Instant at);

	/** As {@link #transition}, and sets the time by which a payment must be made (for {@code AWAITING_PAYMENT}). */
	boolean transition(UUID id, java.util.Set<AppointmentStatus> from, AppointmentStatus to, String reason, Instant at,
			Instant paymentDueAt);

	/** When the appointment was completed, if it is completed now (the latest move to {@code COMPLETED}). */
	Optional<Instant> completedAt(UUID appointmentId);

	void appendHistory(UUID appointmentId, AppointmentStatus from, AppointmentStatus to, String actorKind,
			UUID actorUserId, String reason, Instant at);

	/**
	 * Expires pending requests nobody answered in time, reschedule requests the patient left unanswered, or whose
	 * slot has started, and accepted appointments not paid for in time; frees them, writes the history and queues a notification to both people. Returns how many.
	 */
	int expireOverdue(Instant now, Instant requestsCreatedBefore, Instant rescheduleAskedBefore);

	/** Queues one reminder to the patient of each confirmed appointment starting within the horizon. Returns how many. */
	int queueReminders(Instant now, Instant horizon);

	// ---- outbox (transactional: written in the same transaction as the change it reports) ----

	void enqueue(UUID recipientUserId, NotificationKind kind, UUID appointmentId, Instant at);

	/** Locks a batch of unsent rows so that two relays never take the same one. */
	List<OutboxRow> claimPending(int limit);

	void markSent(long id, Instant at);

	/** Counts the failed attempt; true if the row reached the limit and was parked as dead. */
	boolean markFailed(long id, int maxAttempts);

	/** Removes delivered rows older than the cut-off. */
	int purgeSent(Instant cutoff);

	record OutboxRow(long id, UUID recipientUserId, String kind, UUID appointmentId) {
	}

	record SlotRow(Slot slot, boolean booked) {
	}
}
