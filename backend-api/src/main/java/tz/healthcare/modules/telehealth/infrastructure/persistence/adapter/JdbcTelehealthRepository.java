package tz.healthcare.modules.telehealth.infrastructure.persistence.adapter;

import java.sql.ResultSet;
import java.sql.SQLException;
import java.sql.Timestamp;
import java.time.Instant;
import java.util.List;
import java.util.Optional;
import java.util.UUID;

import org.springframework.beans.factory.annotation.Qualifier;
import org.springframework.jdbc.core.simple.JdbcClient;
import org.springframework.stereotype.Repository;

import tz.healthcare.modules.telehealth.domain.enums.PatientState;
import tz.healthcare.modules.telehealth.domain.enums.SessionOutcome;
import tz.healthcare.modules.telehealth.domain.enums.SessionStatus;
import tz.healthcare.modules.telehealth.domain.enums.Side;
import tz.healthcare.modules.telehealth.domain.model.Revocation;
import tz.healthcare.modules.telehealth.domain.model.TeleSession;
import tz.healthcare.modules.telehealth.domain.repository.TelehealthRepository;

/** Video sessions on the module's own database role. All values are bound parameters. */
@Repository
class JdbcTelehealthRepository implements TelehealthRepository {

	private static final String SESSION = """
			SELECT id, appointment_id, professional_id, patient_public_id, subject_relationship, provider_name, starts_at,
			       ends_at, channel, patient_uid, provider_uid, media_key_enc, status, patient_state,
			       limits_acknowledged_at, admitted_at, outcome, identity_confirmed, ended_at, created_at
			FROM telehealth.sessions
			""";

	private final JdbcClient jdbc;

	JdbcTelehealthRepository(@Qualifier("telehealthJdbc") JdbcClient jdbc) {
		this.jdbc = jdbc;
	}

	@Override
	public void lockAppointment(UUID appointmentId) {
		jdbc.sql("SELECT pg_advisory_xact_lock(hashtextextended(:key, 0))").param("key", "telehealth|" + appointmentId)
				.query((rs, n) -> n).list();
	}

	@Override
	public Optional<TeleSession> find(UUID id) {
		return jdbc.sql(SESSION + "WHERE id = :id").param("id", id).query((rs, n) -> session(rs)).optional();
	}

	@Override
	public Optional<TeleSession> findForUpdate(UUID id) {
		return jdbc.sql(SESSION + "WHERE id = :id FOR UPDATE").param("id", id).query((rs, n) -> session(rs)).optional();
	}

	@Override
	public Optional<TeleSession> findOpenByAppointment(UUID appointmentId) {
		return jdbc.sql(SESSION + "WHERE appointment_id = :id AND status = 'OPEN'").param("id", appointmentId)
				.query((rs, n) -> session(rs)).optional();
	}

	@Override
	public int countByAppointment(UUID appointmentId) {
		return jdbc.sql("SELECT count(*) FROM telehealth.sessions WHERE appointment_id = :id").param("id", appointmentId)
				.query(Integer.class).single();
	}

	@Override
	public List<UUID> openSessionIds(int limit) {
		return jdbc.sql("SELECT id FROM telehealth.sessions WHERE status = 'OPEN' ORDER BY ends_at LIMIT :limit")
				.param("limit", limit).query(UUID.class).list();
	}

	@Override
	public void insert(TeleSession s) {
		jdbc.sql("""
				INSERT INTO telehealth.sessions (id, appointment_id, professional_id, patient_public_id,
				    subject_relationship, provider_name, starts_at, ends_at, channel, patient_uid, provider_uid,
				    media_key_enc, status, patient_state, created_at)
				VALUES (:id, :appointment, :professional, :publicId, :relationship, :provider, :starts, :ends, :channel,
				    :patientUid, :providerUid, :key, :status, :state, :created)""")
				.param("id", s.id()).param("appointment", s.appointmentId()).param("professional", s.professionalId())
				.param("publicId", s.patientPublicId()).param("relationship", s.subjectRelationship())
				.param("provider", s.providerName()).param("starts", Timestamp.from(s.startsAt()))
				.param("ends", Timestamp.from(s.endsAt())).param("channel", s.channel())
				.param("patientUid", s.patientUid()).param("providerUid", s.providerUid()).param("key", s.mediaKeyEnc())
				.param("status", s.status().name()).param("state", s.patientState().name())
				.param("created", Timestamp.from(s.createdAt())).update();
	}

	@Override
	public void markWaiting(UUID id, Instant at) {
		jdbc.sql("""
				UPDATE telehealth.sessions SET patient_state = 'WAITING', limits_acknowledged_at = :at
				WHERE id = :id AND status = 'OPEN'""").param("at", Timestamp.from(at)).param("id", id).update();
	}

	@Override
	public void markAdmitted(UUID id, Instant at) {
		jdbc.sql("""
				UPDATE telehealth.sessions SET patient_state = 'ADMITTED', admitted_at = :at
				WHERE id = :id AND status = 'OPEN'""").param("at", Timestamp.from(at)).param("id", id).update();
	}

	@Override
	public void markRemoved(UUID id, long newPatientUid) {
		jdbc.sql("""
				UPDATE telehealth.sessions SET patient_state = 'ABSENT', patient_uid = :uid
				WHERE id = :id AND status = 'OPEN'""").param("uid", newPatientUid).param("id", id).update();
	}

	@Override
	public void markEnded(UUID id, SessionOutcome outcome, boolean identityConfirmed, Instant at) {
		jdbc.sql("""
				UPDATE telehealth.sessions SET status = 'ENDED', patient_state = 'ABSENT', media_key_enc = NULL,
				    outcome = :outcome, identity_confirmed = :identity, ended_at = :at
				WHERE id = :id AND status = 'OPEN'""").param("outcome", outcome.name())
				.param("identity", identityConfirmed).param("at", Timestamp.from(at)).param("id", id).update();
	}

	@Override
	public void appendEvent(UUID sessionId, String event, Side side, UUID actorUserId, String code, Instant at) {
		jdbc.sql("""
				INSERT INTO telehealth.session_events (session_id, event, actor_side, actor_user_id, code, recorded_at)
				VALUES (:session, :event, :side, :actor, :code, :at)""")
				.param("session", sessionId).param("event", event).param("side", side.name()).param("actor", actorUserId)
				.param("code", code).param("at", Timestamp.from(at)).update();
	}

	@Override
	public int countConnectionProblems(UUID sessionId) {
		return jdbc.sql("""
				SELECT count(*) FROM telehealth.session_events WHERE session_id = :id AND event = 'CONNECTION_PROBLEM'""")
				.param("id", sessionId).query(Integer.class).single();
	}

	@Override
	public void orderRevocation(UUID sessionId, String channel, Long uid, Instant now, Instant expiresAt) {
		jdbc.sql("""
				INSERT INTO telehealth.revocations (id, session_id, channel, uid, created_at, expires_at, next_attempt_at)
				VALUES (:id, :session, :channel, :uid, :now, :expires, :now)""")
				.param("id", UUID.randomUUID()).param("session", sessionId).param("channel", channel)
				.param("uid", uid, java.sql.Types.BIGINT).param("now", Timestamp.from(now))
				.param("expires", Timestamp.from(expiresAt)).update();
	}

	@Override
	public List<Revocation> claimDueRevocations(Instant now, int limit) {
		// The wait doubles with each attempt, up to a minute.
		return jdbc.sql("""
				UPDATE telehealth.revocations SET attempts = attempts + 1,
				    next_attempt_at = CAST(:now AS timestamptz)
				        + (LEAST(power(2, LEAST(attempts, 6) + 1), 60) * interval '1 second')
				WHERE id IN (SELECT id FROM telehealth.revocations WHERE done_at IS NULL AND next_attempt_at <= :now
				             ORDER BY next_attempt_at LIMIT :limit FOR UPDATE SKIP LOCKED)
				RETURNING id, session_id, channel, uid, expires_at, attempts""")
				.param("now", Timestamp.from(now)).param("limit", limit)
				.query((rs, n) -> new Revocation(rs.getObject("id", UUID.class), rs.getObject("session_id", UUID.class),
						rs.getString("channel"), rs.getObject("uid", Long.class), rs.getTimestamp("expires_at").toInstant(),
						rs.getInt("attempts")))
				.list();
	}

	@Override
	public void finishRevocation(UUID id, boolean accepted, Instant at) {
		jdbc.sql("UPDATE telehealth.revocations SET done_at = :at, result = :result WHERE id = :id AND done_at IS NULL")
				.param("at", Timestamp.from(at)).param("result", accepted ? "DONE" : "EXPIRED").param("id", id).update();
	}

	private static TeleSession session(ResultSet rs) throws SQLException {
		String outcome = rs.getString("outcome");
		return new TeleSession(rs.getObject("id", UUID.class), rs.getObject("appointment_id", UUID.class),
				rs.getObject("professional_id", UUID.class), rs.getString("patient_public_id"),
				rs.getString("subject_relationship"), rs.getString("provider_name"), instant(rs, "starts_at"),
				instant(rs, "ends_at"), rs.getString("channel"), rs.getLong("patient_uid"), rs.getLong("provider_uid"),
				rs.getString("media_key_enc"), SessionStatus.valueOf(rs.getString("status")),
				PatientState.valueOf(rs.getString("patient_state")), instant(rs, "limits_acknowledged_at"),
				instant(rs, "admitted_at"), outcome == null ? null : SessionOutcome.valueOf(outcome),
				rs.getBoolean("identity_confirmed"), instant(rs, "ended_at"), instant(rs, "created_at"));
	}

	private static Instant instant(ResultSet rs, String column) throws SQLException {
		Timestamp value = rs.getTimestamp(column);
		return value == null ? null : value.toInstant();
	}
}
