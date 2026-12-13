package tz.healthcare.modules.patient.infrastructure.persistence.adapter;

import java.sql.Date;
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

import tz.healthcare.modules.patient.domain.model.Dependant;
import tz.healthcare.modules.patient.domain.model.EncryptedIdentity;
import tz.healthcare.modules.patient.domain.repository.DependantRepository;

/** Dependants on the patients module's own database role. Every lookup is scoped to the guardian. */
@Repository
class JdbcDependantRepository implements DependantRepository {

	private static final String SELECT = """
			SELECT id, guardian_patient_id, patient_public_id, relationship, authority_status, access_scope,
			       valid_until, status, created_at FROM patients.dependants""";

	private final JdbcClient jdbc;

	JdbcDependantRepository(@Qualifier("patientsJdbc") JdbcClient jdbc) {
		this.jdbc = jdbc;
	}

	@Override
	public Optional<tz.healthcare.shared.idempotency.IdempotencyKey.Stored> findIdempotent(UUID userId, String key) {
		jdbc.sql("DELETE FROM patients.idempotency_keys WHERE user_id = :u AND idem_key = :k AND created_at < :cutoff")
				.param("u", userId).param("k", key)
				.param("cutoff", Timestamp.from(Instant.now().minus(tz.healthcare.shared.idempotency.IdempotencyKey.RETENTION)))
				.update();
		return jdbc.sql("SELECT request_hash, resource_id FROM patients.idempotency_keys WHERE user_id = :u AND idem_key = :k")
				.param("u", userId).param("k", key)
				.query((rs, n) -> new tz.healthcare.shared.idempotency.IdempotencyKey.Stored(rs.getString("request_hash"),
						rs.getObject("resource_id", UUID.class)))
				.optional();
	}

	@Override
	public void storeIdempotent(UUID userId, String key, String requestHash, UUID resourceId, Instant at) {
		try {
			jdbc.sql("INSERT INTO patients.idempotency_keys (user_id, idem_key, request_hash, resource_id, created_at) "
					+ "VALUES (:u, :k, :h, :r, :at)").param("u", userId).param("k", key).param("h", requestHash)
					.param("r", resourceId).param("at", Timestamp.from(at)).update();
		}
		catch (org.springframework.dao.DuplicateKeyException ex) {
			throw new tz.healthcare.shared.error.DomainExceptions.Conflict(
					"The same request is already being processed. Retry shortly.");
		}
	}

	@Override
	public boolean insert(Dependant d, String legalNameEnc, String dateOfBirthEnc) {
		return jdbc.sql("""
				INSERT INTO patients.dependants (id, guardian_patient_id, patient_public_id, legal_name_enc,
				    date_of_birth_enc, relationship, authority_status, access_scope, valid_until, status, created_at)
				SELECT :id, :g, :pid, :n, :d, :rel, :auth, :scope, :until, :status, :at
				 WHERE NOT EXISTS (SELECT 1 FROM patients.patient_profiles WHERE patient_public_id = :pid)
				ON CONFLICT DO NOTHING""").param("id", d.id()).param("g", d.guardianPatientId())
				.param("pid", d.publicId()).param("n", legalNameEnc).param("d", dateOfBirthEnc)
				.param("rel", d.relationship()).param("auth", d.authorityStatus()).param("scope", d.accessScope())
				.param("until", Date.valueOf(d.validUntil())).param("status", d.status())
				.param("at", Timestamp.from(d.createdAt())).update() == 1;
	}

	@Override
	public List<Dependant> findByGuardian(UUID guardianPatientId) {
		return jdbc.sql(SELECT + " WHERE guardian_patient_id = :g ORDER BY created_at, id").param("g", guardianPatientId)
				.query(JdbcDependantRepository::dependant).list();
	}

	@Override
	public Optional<Dependant> find(UUID guardianPatientId, UUID dependantId) {
		return jdbc.sql(SELECT + " WHERE guardian_patient_id = :g AND id = :id").param("g", guardianPatientId)
				.param("id", dependantId).query(JdbcDependantRepository::dependant).optional();
	}

	@Override
	public long countActive(UUID guardianPatientId) {
		return jdbc.sql("SELECT count(*) FROM patients.dependants WHERE guardian_patient_id = :g AND status = 'ACTIVE'")
				.param("g", guardianPatientId).query(Long.class).single();
	}

	@Override
	public Optional<EncryptedIdentity> findIdentity(UUID guardianPatientId, UUID dependantId) {
		return jdbc.sql("""
				SELECT legal_name_enc, date_of_birth_enc FROM patients.dependants
				 WHERE guardian_patient_id = :g AND id = :id""").param("g", guardianPatientId)
				.param("id", dependantId)
				.query((rs, n) -> new EncryptedIdentity(rs.getString("legal_name_enc"),
						rs.getString("date_of_birth_enc"), null, null))
				.optional();
	}

	@Override
	public boolean remove(UUID guardianPatientId, UUID dependantId, Instant at) {
		return jdbc.sql("""
				UPDATE patients.dependants SET status = 'REMOVED', removed_at = :at
				 WHERE id = :id AND guardian_patient_id = :g AND status = 'ACTIVE'""").param("at", Timestamp.from(at))
				.param("id", dependantId).param("g", guardianPatientId).update() == 1;
	}

	private static Dependant dependant(ResultSet rs, int n) throws SQLException {
		return new Dependant(rs.getObject("id", UUID.class), rs.getObject("guardian_patient_id", UUID.class),
				rs.getString("patient_public_id"), rs.getString("relationship"), rs.getString("authority_status"),
				rs.getString("access_scope"), rs.getDate("valid_until").toLocalDate(), rs.getString("status"),
				rs.getTimestamp("created_at").toInstant());
	}
}
