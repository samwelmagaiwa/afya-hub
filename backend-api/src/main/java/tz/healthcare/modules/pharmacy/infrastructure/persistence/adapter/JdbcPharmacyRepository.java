package tz.healthcare.modules.pharmacy.infrastructure.persistence.adapter;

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

import tz.healthcare.modules.pharmacy.domain.enums.RejectionReason;
import tz.healthcare.modules.pharmacy.domain.enums.ShareOutcome;
import tz.healthcare.modules.pharmacy.domain.model.Dispensing;
import tz.healthcare.modules.pharmacy.domain.model.PrescriptionShare;
import tz.healthcare.modules.pharmacy.domain.repository.PharmacyRepository;
import tz.healthcare.shared.error.DomainExceptions.Conflict;
import tz.healthcare.shared.idempotency.IdempotencyKey;

/** Pharmacy data on the pharmacy module's own database role. All values are bound parameters. */
@Repository
class JdbcPharmacyRepository implements PharmacyRepository {

	private static final String SHARE = """
			SELECT s.id, s.prescription_id, s.patient_id, s.subject_id, s.subject_public_id, s.facility_id, s.shared_by_user,
			       s.shared_at, s.expires_at, c.outcome, c.reason
			FROM pharmacy.prescription_shares s LEFT JOIN pharmacy.share_closures c ON c.share_id = s.id""";

	private final JdbcClient jdbc;

	JdbcPharmacyRepository(@Qualifier("pharmacyJdbc") JdbcClient jdbc) {
		this.jdbc = jdbc;
	}

	@Override
	public void lockPrescription(UUID prescriptionId) {
		jdbc.sql("SELECT pg_advisory_xact_lock(hashtextextended(:key, 0))").param("key", "pharmacy|" + prescriptionId)
				.query((rs, n) -> n).list();
	}

	@Override
	public Optional<IdempotencyKey.Stored> findIdempotent(UUID userId, String key) {
		return jdbc.sql("SELECT request_hash, resource_id FROM pharmacy.idempotency_keys WHERE user_id = :u AND idem_key = :k")
				.param("u", userId).param("k", key)
				.query((rs, n) -> new IdempotencyKey.Stored(rs.getString("request_hash"), rs.getObject("resource_id", UUID.class)))
				.optional();
	}

	@Override
	public void storeIdempotent(UUID userId, String key, String requestHash, UUID resourceId, Instant at) {
		try {
			jdbc.sql("INSERT INTO pharmacy.idempotency_keys (user_id, idem_key, request_hash, resource_id, created_at) "
					+ "VALUES (:u, :k, :h, :r, :at)").param("u", userId).param("k", key).param("h", requestHash)
					.param("r", resourceId).param("at", Timestamp.from(at)).update();
		}
		catch (DuplicateKeyException ex) {
			throw new Conflict("The same request is already being processed. Retry shortly.");
		}
	}

	@Override
	public void insertShare(PrescriptionShare s) {
		jdbc.sql("""
				INSERT INTO pharmacy.prescription_shares (id, prescription_id, patient_id, subject_id, subject_public_id,
				    facility_id, shared_by_user, shared_at, expires_at)
				VALUES (:id, :prescription, :patient, :subject, :subjectPublic, :facility, :user, :shared, :expires)""")
				.param("id", s.id()).param("prescription", s.prescriptionId()).param("patient", s.patientId())
				.param("subject", s.subjectId()).param("subjectPublic", s.subjectPublicId()).param("facility", s.facilityId())
				.param("user", s.sharedByUser()).param("shared", Timestamp.from(s.sharedAt()))
				.param("expires", Timestamp.from(s.expiresAt())).update();
	}

	@Override
	public Optional<PrescriptionShare> findShare(UUID shareId) {
		return jdbc.sql(SHARE + " WHERE s.id = :id").param("id", shareId).query((rs, n) -> share(rs)).optional();
	}

	@Override
	public List<PrescriptionShare> sharesOfPrescription(UUID prescriptionId) {
		return jdbc.sql(SHARE + " WHERE s.prescription_id = :p ORDER BY s.seq").param("p", prescriptionId)
				.query((rs, n) -> share(rs)).list();
	}

	@Override
	public List<PrescriptionShare> sharesOfPatient(UUID patientId, int limit) {
		return jdbc.sql(SHARE + " WHERE s.patient_id = :p ORDER BY s.seq DESC LIMIT :limit").param("p", patientId)
				.param("limit", limit).query((rs, n) -> share(rs)).list();
	}

	@Override
	public List<PrescriptionShare> unclosedSharesOfFacility(UUID facilityId, Instant now, int limit) {
		return jdbc.sql(SHARE + " WHERE s.facility_id = :f AND s.expires_at > :now AND c.share_id IS NULL ORDER BY s.seq LIMIT :limit")
				.param("f", facilityId).param("now", Timestamp.from(now)).param("limit", limit).query((rs, n) -> share(rs)).list();
	}

	@Override
	public boolean insertClosure(UUID shareId, ShareOutcome outcome, RejectionReason reason, UUID closedBy, Instant at) {
		return jdbc.sql("""
				INSERT INTO pharmacy.share_closures (share_id, outcome, reason, closed_by, closed_at)
				VALUES (:id, :outcome, :reason, :by, :at) ON CONFLICT (share_id) DO NOTHING""")
				.param("id", shareId).param("outcome", outcome.name()).param("reason", reason == null ? null : reason.name())
				.param("by", closedBy).param("at", Timestamp.from(at)).update() == 1;
	}

	@Override
	public void insertDispensing(Dispensing d) {
		jdbc.sql("""
				INSERT INTO pharmacy.dispensings (id, share_id, prescription_id, facility_id, professional_id, pharmacist_name,
				    lines_enc, counselled, dispensed_at)
				VALUES (:id, :share, :prescription, :facility, :professional, :name, :lines, :counselled, :at)""")
				.param("id", d.id()).param("share", d.shareId()).param("prescription", d.prescriptionId())
				.param("facility", d.facilityId()).param("professional", d.professionalId()).param("name", d.pharmacistName())
				.param("lines", d.linesEnc()).param("counselled", d.counselled()).param("at", Timestamp.from(d.dispensedAt()))
				.update();
	}

	@Override
	public List<Dispensing> dispensingsOfPrescription(UUID prescriptionId) {
		return jdbc.sql("""
				SELECT id, share_id, prescription_id, facility_id, professional_id, pharmacist_name, lines_enc, counselled,
				       dispensed_at
				FROM pharmacy.dispensings WHERE prescription_id = :p ORDER BY seq""").param("p", prescriptionId)
				.query((rs, n) -> new Dispensing(rs.getObject("id", UUID.class), rs.getObject("share_id", UUID.class),
						rs.getObject("prescription_id", UUID.class), rs.getObject("facility_id", UUID.class),
						rs.getObject("professional_id", UUID.class), rs.getString("pharmacist_name"), rs.getString("lines_enc"),
						rs.getBoolean("counselled"), rs.getTimestamp("dispensed_at").toInstant()))
				.list();
	}

	private static PrescriptionShare share(ResultSet rs) throws SQLException {
		String outcome = rs.getString("outcome");
		String reason = rs.getString("reason");
		return new PrescriptionShare(rs.getObject("id", UUID.class), rs.getObject("prescription_id", UUID.class),
				rs.getObject("patient_id", UUID.class), rs.getObject("subject_id", UUID.class), rs.getString("subject_public_id"),
				rs.getObject("facility_id", UUID.class), rs.getObject("shared_by_user", UUID.class),
				rs.getTimestamp("shared_at").toInstant(), rs.getTimestamp("expires_at").toInstant(),
				outcome == null ? null : ShareOutcome.valueOf(outcome), reason == null ? null : RejectionReason.valueOf(reason));
	}
}
