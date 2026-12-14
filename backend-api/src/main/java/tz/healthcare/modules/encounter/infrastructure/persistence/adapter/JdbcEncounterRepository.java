package tz.healthcare.modules.encounter.infrastructure.persistence.adapter;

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

import tz.healthcare.modules.encounter.domain.enums.EncounterStatus;
import tz.healthcare.modules.encounter.domain.enums.RecordType;
import tz.healthcare.modules.encounter.domain.model.ClinicalRecord;
import tz.healthcare.modules.encounter.domain.model.Encounter;
import tz.healthcare.modules.encounter.domain.repository.EncounterRepository;
import tz.healthcare.shared.error.DomainExceptions.Conflict;
import tz.healthcare.shared.idempotency.IdempotencyKey;

/** Encounters and clinical records on the encounters module's own database role. All values are bound parameters. */
@Repository
class JdbcEncounterRepository implements EncounterRepository {

	private static final String COLUMNS = """
			id, appointment_id, patient_id, subject_id, subject_public_id, subject_relationship, professional_id,
			provider_name, facility_id, family, mode, status, started_at, completed_at""";
	private static final String RECORD_COLUMNS = """
			id, encounter_id, record_type, body_enc, author_professional_id, author_name, amends_record_id, signed_at""";

	private final JdbcClient jdbc;

	JdbcEncounterRepository(@Qualifier("encountersJdbc") JdbcClient jdbc) {
		this.jdbc = jdbc;
	}

	@Override
	public Optional<IdempotencyKey.Stored> findIdempotent(UUID userId, String key) {
		return jdbc.sql("SELECT request_hash, resource_id FROM encounters.idempotency_keys WHERE user_id = :u AND idem_key = :k")
				.param("u", userId).param("k", key)
				.query((rs, n) -> new IdempotencyKey.Stored(rs.getString("request_hash"), rs.getObject("resource_id", UUID.class)))
				.optional();
	}

	@Override
	public void storeIdempotent(UUID userId, String key, String requestHash, UUID resourceId, Instant at) {
		try {
			jdbc.sql("INSERT INTO encounters.idempotency_keys (user_id, idem_key, request_hash, resource_id, created_at) "
					+ "VALUES (:u, :k, :h, :r, :at)").param("u", userId).param("k", key).param("h", requestHash)
					.param("r", resourceId).param("at", Timestamp.from(at)).update();
		}
		catch (DuplicateKeyException ex) {
			throw new Conflict("The same request is already being processed. Retry shortly.");
		}
	}

	@Override
	public Optional<Encounter> find(UUID id) {
		return jdbc.sql("SELECT " + COLUMNS + " FROM encounters.encounters WHERE id = :id").param("id", id)
				.query((rs, n) -> encounter(rs)).optional();
	}

	@Override
	public Optional<Encounter> findByAppointment(UUID appointmentId) {
		return jdbc.sql("SELECT " + COLUMNS + " FROM encounters.encounters WHERE appointment_id = :a")
				.param("a", appointmentId).query((rs, n) -> encounter(rs)).optional();
	}

	@Override
	public boolean insertIfAbsent(Encounter e) {
		return jdbc.sql("""
				INSERT INTO encounters.encounters (id, appointment_id, patient_id, subject_id, subject_public_id,
				    subject_relationship, professional_id, provider_name, facility_id, family, mode, status, started_at)
				VALUES (:id, :appointment, :patient, :subject, :publicId, :relationship, :professional, :providerName,
				    :facility, :family, :mode, :status, :startedAt)
				ON CONFLICT (appointment_id) DO NOTHING""")
				.param("id", e.id()).param("appointment", e.appointmentId()).param("patient", e.patientId())
				.param("subject", e.subjectId()).param("publicId", e.subjectPublicId())
				.param("relationship", e.subjectRelationship()).param("professional", e.professionalId())
				.param("providerName", e.providerName()).param("facility", e.facilityId()).param("family", e.family())
				.param("mode", e.mode()).param("status", e.status().name()).param("startedAt", Timestamp.from(e.startedAt()))
				.update() == 1;
	}

	@Override
	public Optional<Encounter> lock(UUID id) {
		return jdbc.sql("SELECT " + COLUMNS + " FROM encounters.encounters WHERE id = :id FOR UPDATE").param("id", id)
				.query((rs, n) -> encounter(rs)).optional();
	}

	@Override
	public boolean complete(UUID id, Instant at) {
		return jdbc.sql("UPDATE encounters.encounters SET status = 'COMPLETED', completed_at = :at "
				+ "WHERE id = :id AND status = 'IN_PROGRESS'").param("id", id).param("at", Timestamp.from(at)).update() == 1;
	}

	@Override
	public List<Encounter> findByProfessional(UUID professionalId, EncounterStatus status, Instant from, Instant to,
			int limit) {
		return list("professional_id", professionalId, status, from, to, limit);
	}

	@Override
	public List<Encounter> findByPatient(UUID patientId, EncounterStatus status, Instant from, Instant to, int limit) {
		return list("patient_id", patientId, status, from, to, limit);
	}

	private List<Encounter> list(String ownerColumn, UUID owner, EncounterStatus status, Instant from, Instant to,
			int limit) {
		return jdbc.sql("SELECT " + COLUMNS + " FROM encounters.encounters WHERE " + ownerColumn
				+ " = :owner AND started_at >= :from AND started_at < :to AND (CAST(:status AS varchar) IS NULL OR status = :status) "
				+ "ORDER BY started_at DESC, id LIMIT :limit")
				.param("owner", owner).param("from", Timestamp.from(from)).param("to", Timestamp.from(to))
				.param("status", status == null ? null : status.name()).param("limit", limit)
				.query((rs, n) -> encounter(rs)).list();
	}

	@Override
	public void insertRecord(ClinicalRecord r, Instant createdAt) {
		jdbc.sql("""
				INSERT INTO encounters.clinical_records (id, encounter_id, record_type, body_enc, author_professional_id,
				    author_name, amends_record_id, created_at, signed_at)
				VALUES (:id, :encounter, :type, :body, :author, :authorName, :amends, :at, :at)""")
				.param("id", r.id()).param("encounter", r.encounterId()).param("type", r.type().name())
				.param("body", r.bodyEnc()).param("author", r.authorProfessionalId()).param("authorName", r.authorName())
				.param("amends", r.amendsRecordId()).param("at", Timestamp.from(createdAt)).update();
	}

	@Override
	public Optional<ClinicalRecord> findRecord(UUID id) {
		return jdbc.sql("SELECT " + RECORD_COLUMNS + " FROM encounters.clinical_records WHERE id = :id").param("id", id)
				.query((rs, n) -> record(rs)).optional();
	}

	@Override
	public boolean recordExists(UUID encounterId, UUID recordId) {
		return jdbc.sql("SELECT EXISTS (SELECT 1 FROM encounters.clinical_records WHERE id = :r AND encounter_id = :e)")
				.param("r", recordId).param("e", encounterId).query(Boolean.class).single();
	}

	@Override
	public List<ClinicalRecord> records(UUID encounterId) {
		return jdbc.sql("SELECT " + RECORD_COLUMNS + " FROM encounters.clinical_records WHERE encounter_id = :e ORDER BY seq")
				.param("e", encounterId).query((rs, n) -> record(rs)).list();
	}

	@Override
	public long countRecords(UUID encounterId) {
		return jdbc.sql("SELECT count(*) FROM encounters.clinical_records WHERE encounter_id = :e")
				.param("e", encounterId).query(Long.class).single();
	}

	private static Encounter encounter(ResultSet rs) throws SQLException {
		Timestamp completed = rs.getTimestamp("completed_at");
		return new Encounter(rs.getObject("id", UUID.class), rs.getObject("appointment_id", UUID.class),
				rs.getObject("patient_id", UUID.class), rs.getObject("subject_id", UUID.class),
				rs.getString("subject_public_id"), rs.getString("subject_relationship"),
				rs.getObject("professional_id", UUID.class), rs.getString("provider_name"),
				rs.getObject("facility_id", UUID.class), rs.getString("family"), rs.getString("mode"),
				EncounterStatus.valueOf(rs.getString("status")), rs.getTimestamp("started_at").toInstant(),
				completed == null ? null : completed.toInstant());
	}

	private static ClinicalRecord record(ResultSet rs) throws SQLException {
		return new ClinicalRecord(rs.getObject("id", UUID.class), rs.getObject("encounter_id", UUID.class),
				RecordType.valueOf(rs.getString("record_type")), rs.getString("body_enc"),
				rs.getObject("author_professional_id", UUID.class), rs.getString("author_name"),
				rs.getObject("amends_record_id", UUID.class), rs.getTimestamp("signed_at").toInstant());
	}
}
