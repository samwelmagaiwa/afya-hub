package tz.healthcare.modules.followup.infrastructure.persistence.adapter;

import java.sql.ResultSet;
import java.sql.SQLException;
import java.sql.Timestamp;
import java.time.Instant;
import java.util.List;
import java.util.Optional;
import java.util.UUID;

import org.springframework.beans.factory.annotation.Qualifier;
import org.springframework.dao.DuplicateKeyException;
import org.springframework.jdbc.core.simple.JdbcClient;
import org.springframework.stereotype.Repository;

import tz.healthcare.modules.followup.domain.enums.ReviewAction;
import tz.healthcare.modules.followup.domain.model.CareEpisode;
import tz.healthcare.modules.followup.domain.model.FollowUp;
import tz.healthcare.modules.followup.domain.model.FollowUpResponse;
import tz.healthcare.modules.followup.domain.model.FollowUpReview;
import tz.healthcare.modules.followup.domain.model.StoredFollowUp;
import tz.healthcare.modules.followup.domain.repository.FollowUpRepository;
import tz.healthcare.shared.error.DomainExceptions.Conflict;
import tz.healthcare.shared.idempotency.IdempotencyKey;

/** Care episodes and follow-ups on the follow-up module's own database role. All values are bound parameters. */
@Repository
class JdbcFollowUpRepository implements FollowUpRepository {

	private static final String EPISODE = """
			SELECT e.id, e.encounter_id, e.patient_id, e.subject_id, e.subject_public_id, e.professional_id, e.facility_id,
			       e.title_enc, e.opened_at, c.closed_at
			FROM followup.care_episodes e LEFT JOIN followup.care_episode_closures c ON c.episode_id = e.id""";

	private static final String FOLLOW_UP = """
			SELECT f.id, f.episode_id, f.channel, f.due_at, f.question_count, f.questions_enc, f.created_by, f.created_at,
			       e.encounter_id, e.patient_id, e.subject_id, e.subject_public_id, e.professional_id, e.facility_id, e.title_enc,
			       e.opened_at, ec.closed_at,
			       r.responder_user, r.answers_enc, r.red_flag, r.responded_at,
			       v.professional_id AS v_professional, v.action AS v_action, v.note_enc AS v_note, v.reviewed_at AS v_at,
			       x.cancelled_at AS x_at
			FROM followup.follow_ups f
			JOIN followup.care_episodes e ON e.id = f.episode_id
			LEFT JOIN followup.care_episode_closures ec ON ec.episode_id = e.id
			LEFT JOIN followup.follow_up_responses r ON r.follow_up_id = f.id
			LEFT JOIN followup.follow_up_reviews v ON v.follow_up_id = f.id
			LEFT JOIN followup.follow_up_cancellations x ON x.follow_up_id = f.id""";

	private final JdbcClient jdbc;

	JdbcFollowUpRepository(@Qualifier("followupJdbc") JdbcClient jdbc) {
		this.jdbc = jdbc;
	}

	@Override
	public Optional<IdempotencyKey.Stored> findIdempotent(UUID userId, String key) {
		return jdbc.sql("SELECT request_hash, resource_id FROM followup.idempotency_keys WHERE user_id = :u AND idem_key = :k")
				.param("u", userId).param("k", key)
				.query((rs, n) -> new IdempotencyKey.Stored(rs.getString("request_hash"), rs.getObject("resource_id", UUID.class)))
				.optional();
	}

	@Override
	public void storeIdempotent(UUID userId, String key, String requestHash, UUID resourceId, Instant at) {
		try {
			jdbc.sql("INSERT INTO followup.idempotency_keys (user_id, idem_key, request_hash, resource_id, created_at) "
					+ "VALUES (:u, :k, :h, :r, :at)").param("u", userId).param("k", key).param("h", requestHash)
					.param("r", resourceId).param("at", Timestamp.from(at)).update();
		}
		catch (DuplicateKeyException ex) {
			throw new Conflict("The same request is already being processed. Retry shortly.");
		}
	}

	@Override
	public boolean insertEpisode(CareEpisode e) {
		try {
			jdbc.sql("""
					INSERT INTO followup.care_episodes (id, encounter_id, patient_id, subject_id, subject_public_id, professional_id,
					    facility_id, title_enc, opened_at)
					VALUES (:id, :encounter, :patient, :subject, :subjectPublic, :professional, :facility, :title, :opened)""")
					.param("id", e.id()).param("encounter", e.encounterId()).param("patient", e.patientId())
					.param("subject", e.subjectId()).param("subjectPublic", e.subjectPublicId())
					.param("professional", e.professionalId()).param("facility", e.facilityId()).param("title", e.titleEnc())
					.param("opened", Timestamp.from(e.openedAt())).update();
			return true;
		}
		catch (DuplicateKeyException ex) {
			return false;
		}
	}

	@Override
	public Optional<CareEpisode> findEpisode(UUID id) {
		return jdbc.sql(EPISODE + " WHERE e.id = :id").param("id", id).query((rs, n) -> episode(rs)).optional();
	}

	@Override
	public Optional<CareEpisode> findEpisodeByEncounter(UUID encounterId) {
		return jdbc.sql(EPISODE + " WHERE e.encounter_id = :e").param("e", encounterId).query((rs, n) -> episode(rs)).optional();
	}

	@Override
	public boolean insertClosure(UUID episodeId, UUID professionalId, Instant at) {
		try {
			jdbc.sql("INSERT INTO followup.care_episode_closures (episode_id, professional_id, closed_at) VALUES (:e, :p, :at)")
					.param("e", episodeId).param("p", professionalId).param("at", Timestamp.from(at)).update();
			return true;
		}
		catch (DuplicateKeyException ex) {
			return false;
		}
	}

	@Override
	public void insertFollowUp(FollowUp f) {
		jdbc.sql("""
				INSERT INTO followup.follow_ups (id, episode_id, channel, due_at, question_count, questions_enc, created_by, created_at)
				VALUES (:id, :episode, :channel, :due, :count, :questions, :by, :at)""")
				.param("id", f.id()).param("episode", f.episodeId()).param("channel", f.channel())
				.param("due", Timestamp.from(f.dueAt())).param("count", f.questionCount()).param("questions", f.questionsEnc())
				.param("by", f.createdBy()).param("at", Timestamp.from(f.createdAt())).update();
	}

	@Override
	public int countFollowUps(UUID episodeId) {
		return jdbc.sql("SELECT count(*) FROM followup.follow_ups WHERE episode_id = :e").param("e", episodeId)
				.query(Integer.class).single();
	}

	@Override
	public Optional<StoredFollowUp> findFollowUp(UUID id) {
		return jdbc.sql(FOLLOW_UP + " WHERE f.id = :id").param("id", id).query((rs, n) -> stored(rs)).optional();
	}

	@Override
	public List<StoredFollowUp> byEpisode(UUID episodeId) {
		return jdbc.sql(FOLLOW_UP + " WHERE f.episode_id = :e ORDER BY f.due_at, f.seq").param("e", episodeId)
				.query((rs, n) -> stored(rs)).list();
	}

	@Override
	public List<StoredFollowUp> byPatient(UUID patientId, int limit) {
		return jdbc.sql(FOLLOW_UP + " WHERE e.patient_id = :p ORDER BY f.due_at DESC, f.seq DESC LIMIT :limit")
				.param("p", patientId).param("limit", limit).query((rs, n) -> stored(rs)).list();
	}

	@Override
	public List<StoredFollowUp> byProfessional(UUID professionalId, int limit) {
		return jdbc.sql(FOLLOW_UP + " WHERE e.professional_id = :p ORDER BY f.due_at DESC, f.seq DESC LIMIT :limit")
				.param("p", professionalId).param("limit", limit).query((rs, n) -> stored(rs)).list();
	}

	@Override
	public boolean insertCancellation(UUID followUpId, UUID professionalId, Instant at) {
		try {
			jdbc.sql("INSERT INTO followup.follow_up_cancellations (follow_up_id, professional_id, cancelled_at) VALUES (:f, :p, :at)")
					.param("f", followUpId).param("p", professionalId).param("at", Timestamp.from(at)).update();
			return true;
		}
		catch (DuplicateKeyException ex) {
			return false;
		}
	}

	@Override
	public boolean insertResponse(FollowUpResponse r) {
		try {
			jdbc.sql("""
					INSERT INTO followup.follow_up_responses (follow_up_id, responder_user, answers_enc, red_flag, responded_at)
					VALUES (:f, :u, :answers, :flag, :at)""").param("f", r.followUpId()).param("u", r.responderUser())
					.param("answers", r.answersEnc()).param("flag", r.redFlag()).param("at", Timestamp.from(r.respondedAt())).update();
			return true;
		}
		catch (DuplicateKeyException ex) {
			return false;
		}
	}

	@Override
	public boolean insertReview(FollowUpReview v) {
		try {
			jdbc.sql("""
					INSERT INTO followup.follow_up_reviews (follow_up_id, professional_id, action, note_enc, reviewed_at)
					VALUES (:f, :p, :action, :note, :at)""").param("f", v.followUpId()).param("p", v.professionalId())
					.param("action", v.action().name()).param("note", v.noteEnc()).param("at", Timestamp.from(v.reviewedAt())).update();
			return true;
		}
		catch (DuplicateKeyException ex) {
			return false;
		}
	}

	private static CareEpisode episode(ResultSet rs) throws SQLException {
		Timestamp closed = rs.getTimestamp("closed_at");
		return new CareEpisode(rs.getObject("id", UUID.class), rs.getObject("encounter_id", UUID.class),
				rs.getObject("patient_id", UUID.class), rs.getObject("subject_id", UUID.class), rs.getString("subject_public_id"),
				rs.getObject("professional_id", UUID.class), rs.getObject("facility_id", UUID.class), rs.getString("title_enc"),
				rs.getTimestamp("opened_at").toInstant(), closed == null ? null : closed.toInstant());
	}

	private static StoredFollowUp stored(ResultSet rs) throws SQLException {
		UUID id = rs.getObject("id", UUID.class);
		UUID episodeId = rs.getObject("episode_id", UUID.class);
		Timestamp closed = rs.getTimestamp("closed_at");
		CareEpisode episode = new CareEpisode(episodeId, rs.getObject("encounter_id", UUID.class), rs.getObject("patient_id", UUID.class),
				rs.getObject("subject_id", UUID.class), rs.getString("subject_public_id"), rs.getObject("professional_id", UUID.class),
				rs.getObject("facility_id", UUID.class), rs.getString("title_enc"), rs.getTimestamp("opened_at").toInstant(),
				closed == null ? null : closed.toInstant());
		FollowUp followUp = new FollowUp(id, episodeId, rs.getString("channel"), rs.getTimestamp("due_at").toInstant(),
				rs.getInt("question_count"), rs.getString("questions_enc"), rs.getObject("created_by", UUID.class),
				rs.getTimestamp("created_at").toInstant());
		Timestamp answered = rs.getTimestamp("responded_at");
		FollowUpResponse response = answered == null ? null : new FollowUpResponse(id, rs.getObject("responder_user", UUID.class),
				rs.getString("answers_enc"), rs.getBoolean("red_flag"), answered.toInstant());
		Timestamp reviewed = rs.getTimestamp("v_at");
		FollowUpReview review = reviewed == null ? null : new FollowUpReview(id, rs.getObject("v_professional", UUID.class),
				ReviewAction.valueOf(rs.getString("v_action")), rs.getString("v_note"), reviewed.toInstant());
		Timestamp cancelled = rs.getTimestamp("x_at");
		return new StoredFollowUp(followUp, episode, response, review, cancelled == null ? null : cancelled.toInstant());
	}
}
