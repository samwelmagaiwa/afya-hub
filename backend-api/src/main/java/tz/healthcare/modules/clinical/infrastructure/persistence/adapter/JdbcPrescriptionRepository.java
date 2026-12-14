package tz.healthcare.modules.clinical.infrastructure.persistence.adapter;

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

import tz.healthcare.modules.clinical.domain.enums.CancelReason;
import tz.healthcare.modules.clinical.domain.model.Cancellation;
import tz.healthcare.modules.clinical.domain.model.Prescription;
import tz.healthcare.modules.clinical.domain.model.StoredPrescription;
import tz.healthcare.modules.clinical.domain.repository.PrescriptionRepository;
import tz.healthcare.shared.error.DomainExceptions.Conflict;
import tz.healthcare.shared.error.DomainExceptions.RuleViolation;
import tz.healthcare.shared.idempotency.IdempotencyKey;

/** Prescriptions on the clinical module's own database role. All values are bound parameters. */
@Repository
class JdbcPrescriptionRepository implements PrescriptionRepository {

	private static final String SELECT = """
			SELECT p.id, p.encounter_id, p.patient_id, p.subject_id, p.subject_public_id, p.professional_id, p.prescriber_name,
			       p.profession_code, p.facility_id, p.item_count, p.items_enc, p.replaces_id, p.issued_at, p.expires_at,
			       c.professional_id AS c_professional, c.reason AS c_reason, c.cancelled_at AS c_at
			FROM clinical.prescriptions p LEFT JOIN clinical.prescription_cancellations c ON c.prescription_id = p.id""";

	private final JdbcClient jdbc;

	JdbcPrescriptionRepository(@Qualifier("clinicalJdbc") JdbcClient jdbc) {
		this.jdbc = jdbc;
	}

	@Override
	public Optional<IdempotencyKey.Stored> findIdempotent(UUID userId, String key) {
		return jdbc.sql("SELECT request_hash, resource_id FROM clinical.idempotency_keys WHERE user_id = :u AND idem_key = :k")
				.param("u", userId).param("k", key)
				.query((rs, n) -> new IdempotencyKey.Stored(rs.getString("request_hash"), rs.getObject("resource_id", UUID.class)))
				.optional();
	}

	@Override
	public void storeIdempotent(UUID userId, String key, String requestHash, UUID resourceId, Instant at) {
		try {
			jdbc.sql("INSERT INTO clinical.idempotency_keys (user_id, idem_key, request_hash, resource_id, created_at) "
					+ "VALUES (:u, :k, :h, :r, :at)").param("u", userId).param("k", key).param("h", requestHash)
					.param("r", resourceId).param("at", Timestamp.from(at)).update();
		}
		catch (DuplicateKeyException ex) {
			throw new Conflict("The same request is already being processed. Retry shortly.");
		}
	}

	@Override
	public void insert(Prescription p) {
		try {
			jdbc.sql("""
					INSERT INTO clinical.prescriptions (id, encounter_id, patient_id, subject_id, subject_public_id, professional_id,
					    prescriber_name, profession_code, facility_id, item_count, items_enc, replaces_id, issued_at, expires_at)
					VALUES (:id, :encounter, :patient, :subject, :subjectPublic, :professional, :name, :profession, :facility,
					    :count, :items, :replaces, :issued, :expires)""")
					.param("id", p.id()).param("encounter", p.encounterId()).param("patient", p.patientId())
					.param("subject", p.subjectId()).param("subjectPublic", p.subjectPublicId())
					.param("professional", p.professionalId()).param("name", p.prescriberName())
					.param("profession", p.professionCode()).param("facility", p.facilityId())
					.param("count", p.itemCount()).param("items", p.itemsEnc()).param("replaces", p.replacesId())
					.param("issued", Timestamp.from(p.issuedAt())).param("expires", Timestamp.from(p.expiresAt())).update();
		}
		catch (DuplicateKeyException ex) {
			throw new RuleViolation("That prescription was already replaced.");
		}
	}

	@Override
	public Optional<StoredPrescription> find(UUID id) {
		return jdbc.sql(SELECT + " WHERE p.id = :id").param("id", id).query((rs, n) -> stored(rs)).optional();
	}

	@Override
	public List<StoredPrescription> byEncounter(UUID encounterId) {
		return jdbc.sql(SELECT + " WHERE p.encounter_id = :e ORDER BY p.seq").param("e", encounterId)
				.query((rs, n) -> stored(rs)).list();
	}

	@Override
	public int countByEncounter(UUID encounterId) {
		return jdbc.sql("SELECT count(*) FROM clinical.prescriptions WHERE encounter_id = :e").param("e", encounterId)
				.query(Integer.class).single();
	}

	@Override
	public List<StoredPrescription> byPatient(UUID patientId, int limit) {
		return jdbc.sql(SELECT + " WHERE p.patient_id = :p ORDER BY p.issued_at DESC, p.seq DESC LIMIT :limit")
				.param("p", patientId).param("limit", limit).query((rs, n) -> stored(rs)).list();
	}

	@Override
	public boolean insertCancellation(Cancellation c) {
		try {
			jdbc.sql("INSERT INTO clinical.prescription_cancellations (prescription_id, professional_id, reason, cancelled_at) "
					+ "VALUES (:id, :professional, :reason, :at)").param("id", c.prescriptionId())
					.param("professional", c.professionalId()).param("reason", c.reason().name())
					.param("at", Timestamp.from(c.cancelledAt())).update();
			return true;
		}
		catch (DuplicateKeyException ex) {
			return false;
		}
	}

	private static StoredPrescription stored(ResultSet rs) throws SQLException {
		UUID id = rs.getObject("id", UUID.class);
		Prescription p = new Prescription(id, rs.getObject("encounter_id", UUID.class), rs.getObject("patient_id", UUID.class),
				rs.getObject("subject_id", UUID.class), rs.getString("subject_public_id"),
				rs.getObject("professional_id", UUID.class), rs.getString("prescriber_name"), rs.getString("profession_code"),
				rs.getObject("facility_id", UUID.class), rs.getInt("item_count"), rs.getString("items_enc"),
				rs.getObject("replaces_id", UUID.class), rs.getTimestamp("issued_at").toInstant(),
				rs.getTimestamp("expires_at").toInstant());
		String reason = rs.getString("c_reason");
		Cancellation c = reason == null ? null : new Cancellation(id, rs.getObject("c_professional", UUID.class),
				CancelReason.valueOf(reason), rs.getTimestamp("c_at").toInstant());
		return new StoredPrescription(p, c);
	}
}
