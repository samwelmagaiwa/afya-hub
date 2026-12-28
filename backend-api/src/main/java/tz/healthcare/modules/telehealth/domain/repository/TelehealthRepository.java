package tz.healthcare.modules.telehealth.domain.repository;

import java.time.Instant;
import java.util.List;
import java.util.Optional;
import java.util.UUID;

import tz.healthcare.modules.telehealth.domain.enums.ConnectionProblem;
import tz.healthcare.modules.telehealth.domain.enums.SessionOutcome;
import tz.healthcare.modules.telehealth.domain.enums.Side;
import tz.healthcare.modules.telehealth.domain.model.Revocation;
import tz.healthcare.modules.telehealth.domain.model.TeleSession;

public interface TelehealthRepository {

	/** Serialises everything about one appointment until the transaction ends. */
	void lockAppointment(UUID appointmentId);

	Optional<TeleSession> find(UUID id);

	/** The session, locked until the transaction ends. Every state change starts here. */
	Optional<TeleSession> findForUpdate(UUID id);

	Optional<TeleSession> findOpenByAppointment(UUID appointmentId);

	int countByAppointment(UUID appointmentId);

	List<UUID> openSessionIds(int limit);

	void insert(TeleSession session);

	/** The patient entered the waiting room and accepted the limits of remote care. */
	void markWaiting(UUID id, Instant at);

	void markAdmitted(UUID id, Instant at);

	/** The patient is out, and will be a different participant if admitted again. */
	void markRemoved(UUID id, long newPatientUid);

	/** Ends the session and erases its media key. */
	void markEnded(UUID id, SessionOutcome outcome, boolean identityConfirmed, Instant at);

	void appendEvent(UUID sessionId, String event, Side side, UUID actorUserId, String code, Instant at);

	int countConnectionProblems(UUID sessionId);

	default void appendProblem(UUID sessionId, Side side, UUID actorUserId, ConnectionProblem problem, Instant at) {
		appendEvent(sessionId, "CONNECTION_PROBLEM", side, actorUserId, problem.name(), at);
	}

	void orderRevocation(UUID sessionId, String channel, Long uid, Instant now, Instant expiresAt);

	/** Takes pending orders that are due and pushes their next attempt back, so no other instance takes them. */
	List<Revocation> claimDueRevocations(Instant now, int limit);

	void finishRevocation(UUID id, boolean accepted, Instant at);
}
