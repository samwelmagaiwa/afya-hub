package tz.healthcare.modules.identity.infrastructure.persistence.adapter;

import java.sql.Timestamp;
import java.time.Instant;
import java.util.Optional;
import java.util.UUID;

import org.springframework.beans.factory.annotation.Qualifier;
import org.springframework.jdbc.core.simple.JdbcClient;
import org.springframework.stereotype.Repository;

import tz.healthcare.modules.identity.domain.repository.OtpChallengeRepository;

/** Sign-in challenges on the identity module's own database role. All values are bound parameters. */
@Repository
class JdbcOtpChallengeRepository implements OtpChallengeRepository {

	private final JdbcClient jdbc;

	JdbcOtpChallengeRepository(@Qualifier("identityJdbc") JdbcClient jdbc) {
		this.jdbc = jdbc;
	}

	@Override
	public void lockNumber(String phoneIndex) {
		jdbc.sql("SELECT pg_advisory_xact_lock(hashtextextended(:k, 7102002))").param("k", phoneIndex).query().listOfRows();
	}

	@Override
	public long countForNumberSince(String phoneIndex, Instant since) {
		return count("phone_index", phoneIndex, since);
	}

	@Override
	public long countForDeviceSince(String deviceIndex, Instant since) {
		return count("device_index", deviceIndex, since);
	}

	@Override
	public long countForSourceSince(String sourceIndex, Instant since) {
		return count("source_index", sourceIndex, since);
	}

	// The column name is one of three fixed literals chosen above, never caller input.
	private long count(String column, String value, Instant since) {
		return jdbc.sql("SELECT count(*) FROM identity.otp_challenges WHERE " + column + " = :v AND created_at > :since")
				.param("v", value).param("since", Timestamp.from(since)).query(Long.class).single();
	}

	@Override
	public long countAllSince(Instant since) {
		return jdbc.sql("SELECT count(*) FROM identity.otp_challenges WHERE created_at > :since")
				.param("since", Timestamp.from(since)).query(Long.class).single();
	}

	@Override
	public Optional<Instant> latestCreatedForNumber(String phoneIndex) {
		return jdbc.sql("SELECT max(created_at) FROM identity.otp_challenges WHERE phone_index = :p").param("p", phoneIndex)
				.query((rs, n) -> {
					Timestamp t = rs.getTimestamp(1);
					return t == null ? null : t.toInstant();
				}).optional();
	}

	@Override
	public long wrongAttemptsForNumberSince(String phoneIndex, Instant since) {
		return jdbc.sql("""
				SELECT coalesce(sum(wrong_attempts), 0) FROM identity.otp_challenges
				WHERE phone_index = :p AND created_at > :since""").param("p", phoneIndex).param("since", Timestamp.from(since))
				.query(Long.class).single();
	}

	@Override
	public void replaceActive(String phoneIndex) {
		jdbc.sql("UPDATE identity.otp_challenges SET state = 'REPLACED' WHERE phone_index = :p AND state = 'ACTIVE'")
				.param("p", phoneIndex).update();
	}

	@Override
	public void insert(UUID id, String phoneIndex, String phoneEncrypted, String deviceIndex, String sourceIndex,
			String codeHash, Instant createdAt, Instant expiresAt) {
		jdbc.sql("""
				INSERT INTO identity.otp_challenges (id, phone_index, phone_enc, device_index, source_index, code_hash,
				                                     created_at, expires_at)
				VALUES (:id, :p, :enc, :d, :s, :h, :c, :e)""").param("id", id).param("p", phoneIndex).param("enc", phoneEncrypted)
				.param("d", deviceIndex).param("s", sourceIndex).param("h", codeHash).param("c", Timestamp.from(createdAt))
				.param("e", Timestamp.from(expiresAt)).update();
	}

	@Override
	public Optional<Challenge> findForUpdate(UUID id) {
		return jdbc.sql("""
				SELECT id, phone_index, phone_enc, code_hash, state, wrong_attempts, expires_at
				FROM identity.otp_challenges WHERE id = :id FOR UPDATE""").param("id", id)
				.query((rs, n) -> new Challenge(rs.getObject("id", UUID.class), rs.getString("phone_index"),
						rs.getString("phone_enc"), rs.getString("code_hash"), rs.getString("state"),
						rs.getInt("wrong_attempts"), rs.getTimestamp("expires_at").toInstant()))
				.optional();
	}

	@Override
	public void markUsed(UUID id, Instant at) {
		jdbc.sql("UPDATE identity.otp_challenges SET state = 'USED', used_at = :at WHERE id = :id AND state = 'ACTIVE'")
				.param("id", id).param("at", Timestamp.from(at)).update();
	}

	@Override
	public boolean recordWrongAttempt(UUID id, int limit) {
		return jdbc.sql("""
				UPDATE identity.otp_challenges
				SET wrong_attempts = wrong_attempts + 1,
				    state = CASE WHEN wrong_attempts + 1 >= :limit THEN 'LOCKED' ELSE state END
				WHERE id = :id AND state = 'ACTIVE'
				RETURNING state = 'LOCKED'""").param("id", id).param("limit", limit).query(Boolean.class).optional().orElse(false);
	}

	@Override
	public void markLocked(UUID id) {
		jdbc.sql("UPDATE identity.otp_challenges SET state = 'LOCKED' WHERE id = :id AND state = 'ACTIVE'").param("id", id).update();
	}

	@Override
	public int deleteCreatedBefore(Instant cutoff) {
		jdbc.sql("DELETE FROM identity.sandbox_sms WHERE created_at < :c").param("c", Timestamp.from(cutoff)).update();
		return jdbc.sql("DELETE FROM identity.otp_challenges WHERE created_at < :c").param("c", Timestamp.from(cutoff)).update();
	}
}
