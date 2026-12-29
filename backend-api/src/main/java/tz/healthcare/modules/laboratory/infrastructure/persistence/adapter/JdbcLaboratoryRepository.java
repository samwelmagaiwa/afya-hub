package tz.healthcare.modules.laboratory.infrastructure.persistence.adapter;

import java.sql.ResultSet;
import java.sql.SQLException;
import java.sql.Timestamp;
import java.time.Instant;
import java.util.List;
import java.util.Optional;
import java.util.UUID;
import java.util.stream.Stream;

import org.springframework.beans.factory.annotation.Qualifier;
import org.springframework.jdbc.core.simple.JdbcClient;
import org.springframework.stereotype.Repository;

import tz.healthcare.modules.laboratory.domain.model.LabOrder;
import tz.healthcare.modules.laboratory.domain.model.LabTest;
import tz.healthcare.modules.laboratory.domain.repository.LaboratoryRepository;

/** Laboratory data on the module's own database role. All values are bound parameters. */
@Repository
class JdbcLaboratoryRepository implements LaboratoryRepository {

	private static final String TEST = """
			SELECT t.id, t.code, t.name, t.specimen_type, t.preparation, t.created_by, t.created_at,
			       CASE WHEN w.test_id IS NOT NULL THEN 'WITHDRAWN' WHEN a.test_id IS NOT NULL THEN 'ACTIVE'
			            ELSE 'DRAFT' END AS status
			FROM laboratory.tests t
			LEFT JOIN laboratory.test_events a ON a.test_id = t.id AND a.event = 'APPROVED'
			LEFT JOIN laboratory.test_events w ON w.test_id = t.id AND w.event = 'WITHDRAWN'
			""";

	private static final String ORDER = """
			SELECT o.id, o.encounter_id, o.patient_id, o.subject_id, o.patient_public_id, o.facility_id, o.ordered_by,
			       o.professional_id, o.clinician_name, o.created_at,
			       EXISTS (SELECT 1 FROM laboratory.order_cancellations c WHERE c.order_id = o.id) AS cancelled
			FROM laboratory.orders o
			""";

	/** True of an authorisation {@code a} that is the latest released version, critical and not acknowledged. */
	private static final String UNSEEN_CRITICAL = """
			a.critical
			AND a.version = (SELECT max(b.version) FROM laboratory.authorisations b
			     WHERE b.order_id = a.order_id AND b.test_id = a.test_id)
			AND NOT EXISTS (SELECT 1 FROM laboratory.acknowledgements k
			     WHERE k.order_id = a.order_id AND k.test_id = a.test_id AND k.version = a.version)""";

	/** True of a referral {@code o} with a test whose latest result is not authorised, or an unseen critical result. */
	private static final String OPEN_WORK = """
			EXISTS (SELECT 1 FROM laboratory.order_tests t WHERE t.order_id = o.id AND (
			    NOT EXISTS (SELECT 1 FROM laboratory.authorisations z WHERE z.order_id = t.order_id AND z.test_id = t.test_id
			        AND z.version = (SELECT max(r.version) FROM laboratory.results r
			            WHERE r.order_id = t.order_id AND r.test_id = t.test_id))
			    OR EXISTS (SELECT 1 FROM laboratory.authorisations a WHERE a.order_id = t.order_id AND a.test_id = t.test_id
			        AND %s)))""".formatted(UNSEEN_CRITICAL);

	private final JdbcClient jdbc;

	JdbcLaboratoryRepository(@Qualifier("laboratoryJdbc") JdbcClient jdbc) {
		this.jdbc = jdbc;
	}

	@Override
	public void lock(UUID orderId) {
		jdbc.sql("SELECT pg_advisory_xact_lock(hashtextextended(:key, 0))").param("key", "laboratory|" + orderId)
				.query((rs, n) -> n).list();
	}

	@Override
	public boolean insertTest(LabTest t) {
		return jdbc.sql("""
				INSERT INTO laboratory.tests (id, code, name, specimen_type, preparation, created_by, created_at)
				VALUES (:id, :code, :name, :specimen, :preparation, :by, :at) ON CONFLICT DO NOTHING""")
				.param("id", t.id()).param("code", t.code()).param("name", t.name()).param("specimen", t.specimenType())
				.param("preparation", t.preparation()).param("by", t.createdBy()).param("at", Timestamp.from(t.createdAt()))
				.update() == 1;
	}

	@Override
	public Optional<LabTest> findTest(UUID id) {
		return jdbc.sql(TEST + "WHERE t.id = :id").param("id", id).query((rs, n) -> test(rs)).optional();
	}

	@Override
	public List<LabTest> tests(String status, int limit) {
		return jdbc.sql("SELECT * FROM (" + TEST + ") x WHERE cast(:status AS text) IS NULL OR x.status = :status "
				+ "ORDER BY x.name, x.id LIMIT :limit").param("status", status).param("limit", limit)
				.query((rs, n) -> test(rs)).list();
	}

	@Override
	public boolean recordTestEvent(UUID testId, String event, UUID by, Instant at) {
		return jdbc.sql("""
				INSERT INTO laboratory.test_events (test_id, event, recorded_by, recorded_at)
				VALUES (:t, :event, :by, :at) ON CONFLICT DO NOTHING""")
				.param("t", testId).param("event", event).param("by", by).param("at", Timestamp.from(at)).update() == 1;
	}

	@Override
	public void saveOffering(UUID facilityId, UUID testId, int priceTzs, boolean offered, UUID by, Instant at) {
		jdbc.sql("""
				INSERT INTO laboratory.facility_tests (facility_id, test_id, price_tzs, offered, updated_by, updated_at)
				VALUES (:f, :t, :price, :offered, :by, :at)
				ON CONFLICT (facility_id, test_id) DO UPDATE SET price_tzs = excluded.price_tzs, offered = excluded.offered,
				    updated_by = excluded.updated_by, updated_at = excluded.updated_at""")
				.param("f", facilityId).param("t", testId).param("price", priceTzs).param("offered", offered).param("by", by)
				.param("at", Timestamp.from(at)).update();
	}

	@Override
	public List<Offering> offerings(UUID facilityId) {
		return jdbc.sql("SELECT x.*, f.price_tzs, f.offered FROM laboratory.facility_tests f JOIN (" + TEST
				+ ") x ON x.id = f.test_id WHERE f.facility_id = :f ORDER BY x.name, x.id LIMIT 500").param("f", facilityId)
				.query((rs, n) -> new Offering(test(rs), rs.getInt("price_tzs"), rs.getBoolean("offered"))).list();
	}

	@Override
	public void insertOrder(LabOrder o) {
		jdbc.sql("""
				INSERT INTO laboratory.orders (id, encounter_id, patient_id, subject_id, patient_public_id, facility_id,
				    ordered_by, professional_id, clinician_name, created_at)
				VALUES (:id, :encounter, :patient, :subject, :publicId, :facility, :by, :professional, :name, :at)""")
				.param("id", o.id()).param("encounter", o.encounterId()).param("patient", o.patientId())
				.param("subject", o.subjectId()).param("publicId", o.patientPublicId()).param("facility", o.facilityId())
				.param("by", o.orderedBy()).param("professional", o.professionalId()).param("name", o.clinicianName())
				.param("at", Timestamp.from(o.createdAt())).update();
		for (UUID test : o.testIds()) {
			jdbc.sql("INSERT INTO laboratory.order_tests (order_id, test_id) VALUES (:o, :t)").param("o", o.id())
					.param("t", test).update();
		}
	}

	@Override
	public Optional<LabOrder> findOrder(UUID id) {
		return jdbc.sql(ORDER + "WHERE o.id = :id").param("id", id).query((rs, n) -> head(rs)).optional().map(this::filled);
	}

	@Override
	public List<LabOrder> ofEncounter(UUID encounterId) {
		return many("WHERE o.encounter_id = :id", encounterId, 50);
	}

	@Override
	public List<LabOrder> ofPatient(UUID patientId, int limit) {
		return many("WHERE o.patient_id = :id", patientId, limit);
	}

	@Override
	public List<LabOrder> workQueue(UUID facilityId, int openLimit, int finishedLimit) {
		// Asked for separately, so that finished referrals can never use up the room for work still to do.
		String here = "WHERE o.facility_id = :id AND NOT EXISTS (SELECT 1 FROM laboratory.order_cancellations c"
				+ " WHERE c.order_id = o.id) AND ";
		return Stream.concat(many(here + OPEN_WORK, facilityId, openLimit).stream(),
				many(here + "NOT " + OPEN_WORK, facilityId, finishedLimit).stream()).toList();
	}

	private List<LabOrder> many(String where, UUID id, int limit) {
		return jdbc.sql(ORDER + where + " ORDER BY o.created_at DESC, o.id LIMIT :limit").param("id", id)
				.param("limit", limit).query((rs, n) -> head(rs)).list().stream().map(this::filled).toList();
	}

	@Override
	public void cancel(UUID orderId, UUID by, Instant at) {
		jdbc.sql("""
				INSERT INTO laboratory.order_cancellations (order_id, cancelled_by, cancelled_at)
				VALUES (:o, :by, :at) ON CONFLICT DO NOTHING""")
				.param("o", orderId).param("by", by).param("at", Timestamp.from(at)).update();
	}

	@Override
	public boolean insertSpecimen(UUID id, UUID orderId, String accession, UUID by, Instant at) {
		return jdbc.sql("""
				INSERT INTO laboratory.specimens (id, order_id, accession, collected_by, collected_at)
				VALUES (:id, :o, :accession, :by, :at) ON CONFLICT DO NOTHING""")
				.param("id", id).param("o", orderId).param("accession", accession).param("by", by)
				.param("at", Timestamp.from(at)).update() == 1;
	}

	@Override
	public Optional<UUID> orderOfSpecimen(UUID specimenId) {
		return jdbc.sql("SELECT order_id FROM laboratory.specimens WHERE id = :id").param("id", specimenId)
				.query(UUID.class).optional();
	}

	@Override
	public boolean decideSpecimen(UUID specimenId, boolean received, String reason, UUID by, Instant at) {
		return jdbc.sql("""
				INSERT INTO laboratory.specimen_decisions (specimen_id, received, reason, decided_by, decided_at)
				VALUES (:id, :received, :reason, :by, :at) ON CONFLICT DO NOTHING""")
				.param("id", specimenId).param("received", received).param("reason", reason).param("by", by)
				.param("at", Timestamp.from(at)).update() == 1;
	}

	@Override
	public void insertResult(UUID orderId, UUID testId, int version, String valuesEnc, String correctionReason, UUID by,
			Instant at) {
		jdbc.sql("""
				INSERT INTO laboratory.results (order_id, test_id, version, values_enc, correction_reason, entered_by,
				    entered_at)
				VALUES (:o, :t, :v, :values, :reason, :by, :at)""")
				.param("o", orderId).param("t", testId).param("v", version).param("values", valuesEnc)
				.param("reason", correctionReason).param("by", by).param("at", Timestamp.from(at)).update();
	}

	@Override
	public boolean authorise(UUID orderId, UUID testId, int version, boolean critical, UUID by, Instant at) {
		return jdbc.sql("""
				INSERT INTO laboratory.authorisations (order_id, test_id, version, critical, authorised_by, authorised_at)
				VALUES (:o, :t, :v, :critical, :by, :at) ON CONFLICT DO NOTHING""")
				.param("o", orderId).param("t", testId).param("v", version).param("critical", critical).param("by", by)
				.param("at", Timestamp.from(at)).update() == 1;
	}

	@Override
	public boolean acknowledge(UUID orderId, UUID testId, int version, UUID by, Instant at) {
		return jdbc.sql("""
				INSERT INTO laboratory.acknowledgements (order_id, test_id, version, acknowledged_by, acknowledged_at)
				VALUES (:o, :t, :v, :by, :at) ON CONFLICT DO NOTHING""")
				.param("o", orderId).param("t", testId).param("v", version).param("by", by).param("at", Timestamp.from(at))
				.update() == 1;
	}

	private LabOrder filled(LabOrder h) {
		List<UUID> tests = jdbc.sql("SELECT test_id FROM laboratory.order_tests WHERE order_id = :o ORDER BY test_id")
				.param("o", h.id()).query(UUID.class).list();
		List<LabOrder.Specimen> specimens = jdbc.sql("""
				SELECT s.id, s.accession, s.collected_at, d.received, d.reason FROM laboratory.specimens s
				LEFT JOIN laboratory.specimen_decisions d ON d.specimen_id = s.id
				WHERE s.order_id = :o ORDER BY s.collected_at, s.id""")
				.param("o", h.id())
				.query((rs, n) -> new LabOrder.Specimen(rs.getObject("id", UUID.class), rs.getString("accession"),
						rs.getTimestamp("collected_at").toInstant(), rs.getObject("received", Boolean.class),
						rs.getString("reason")))
				.list();
		List<LabOrder.Result> results = jdbc.sql("""
				SELECT r.test_id, r.version, r.values_enc, r.correction_reason, r.entered_by, r.entered_at, a.authorised_at,
				       coalesce(a.critical, false) AS critical, k.acknowledged_at
				FROM laboratory.results r
				LEFT JOIN laboratory.authorisations a USING (order_id, test_id, version)
				LEFT JOIN laboratory.acknowledgements k USING (order_id, test_id, version)
				WHERE r.order_id = :o ORDER BY r.test_id, r.version""")
				.param("o", h.id())
				.query((rs, n) -> new LabOrder.Result(rs.getObject("test_id", UUID.class), rs.getInt("version"),
						rs.getString("values_enc"), rs.getString("correction_reason"),
						rs.getObject("entered_by", UUID.class), rs.getTimestamp("entered_at").toInstant(),
						instant(rs, "authorised_at"), rs.getBoolean("critical"), instant(rs, "acknowledged_at")))
				.list();
		return new LabOrder(h.id(), h.encounterId(), h.patientId(), h.subjectId(), h.patientPublicId(), h.facilityId(),
				h.orderedBy(), h.professionalId(), h.clinicianName(), h.createdAt(), h.cancelled(), tests, specimens, results);
	}

	private static Instant instant(ResultSet rs, String column) throws SQLException {
		Timestamp t = rs.getTimestamp(column);
		return t == null ? null : t.toInstant();
	}

	private static LabTest test(ResultSet rs) throws SQLException {
		return new LabTest(rs.getObject("id", UUID.class), rs.getString("code"), rs.getString("name"),
				rs.getString("specimen_type"), rs.getString("preparation"), rs.getObject("created_by", UUID.class),
				rs.getTimestamp("created_at").toInstant(), rs.getString("status"));
	}

	private static LabOrder head(ResultSet rs) throws SQLException {
		return new LabOrder(rs.getObject("id", UUID.class), rs.getObject("encounter_id", UUID.class),
				rs.getObject("patient_id", UUID.class), rs.getObject("subject_id", UUID.class),
				rs.getString("patient_public_id"), rs.getObject("facility_id", UUID.class),
				rs.getObject("ordered_by", UUID.class), rs.getObject("professional_id", UUID.class),
				rs.getString("clinician_name"), rs.getTimestamp("created_at").toInstant(), rs.getBoolean("cancelled"),
				List.of(), List.of(), List.of());
	}

	// ---- result notifications ----

	@Override
	public void enqueueNotification(String kind, UUID recipientUserId, UUID subjectId, Instant at) {
		jdbc.sql("INSERT INTO laboratory.notification_outbox (kind, recipient_user_id, subject_id, created_at) "
				+ "VALUES (:k, :u, :s, :at)").param("k", kind).param("u", recipientUserId).param("s", subjectId)
				.param("at", Timestamp.from(at)).update();
	}

	@Override
	public List<OutboxRow> claimNotifications(int limit) {
		return jdbc.sql("SELECT id, kind, recipient_user_id, subject_id FROM laboratory.notification_outbox "
				+ "WHERE sent_at IS NULL AND attempts < 10 ORDER BY id LIMIT :limit FOR UPDATE SKIP LOCKED").param("limit", limit)
				.query((rs, n) -> new OutboxRow(rs.getLong(1), rs.getString(2), rs.getObject(3, UUID.class),
						rs.getObject(4, UUID.class)))
				.list();
	}

	@Override
	public void markNotificationSent(long id, Instant at) {
		jdbc.sql("UPDATE laboratory.notification_outbox SET sent_at = :at WHERE id = :id").param("at", Timestamp.from(at))
				.param("id", id).update();
	}

	@Override
	public void markNotificationFailed(long id) {
		jdbc.sql("UPDATE laboratory.notification_outbox SET attempts = attempts + 1 WHERE id = :id").param("id", id).update();
	}

	@Override
	public int deleteNotificationsSentBefore(Instant before) {
		return jdbc.sql("DELETE FROM laboratory.notification_outbox WHERE sent_at < :before")
				.param("before", Timestamp.from(before)).update();
	}

	@Override
	public List<Overdue> overdueCriticals(Instant before, int maxLevel, int limit) {
		return jdbc.sql("""
				SELECT a.order_id, a.test_id, a.version, o.ordered_by, a.authorised_by, coalesce(e.level, 0) AS level
				FROM laboratory.authorisations a
				JOIN laboratory.orders o ON o.id = a.order_id
				LEFT JOIN LATERAL (SELECT max(x.level) AS level, max(x.recorded_at) AS last FROM laboratory.escalations x
				     WHERE x.order_id = a.order_id AND x.test_id = a.test_id AND x.version = a.version) e ON true
				WHERE a.critical
				  AND a.version = (SELECT max(b.version) FROM laboratory.authorisations b
				       WHERE b.order_id = a.order_id AND b.test_id = a.test_id)
				  AND NOT EXISTS (SELECT 1 FROM laboratory.acknowledgements k
				       WHERE k.order_id = a.order_id AND k.test_id = a.test_id AND k.version = a.version)
				  AND coalesce(e.level, 0) < :max AND coalesce(e.last, a.authorised_at) <= :before
				ORDER BY a.authorised_at, a.order_id, a.test_id LIMIT :limit""").param("before", Timestamp.from(before)).param("max", maxLevel).param("limit", limit)
				.query((rs, n) -> new Overdue(rs.getObject("order_id", UUID.class), rs.getObject("test_id", UUID.class),
						rs.getInt("version"), rs.getInt("level"), rs.getObject("ordered_by", UUID.class),
						rs.getObject("authorised_by", UUID.class)))
				.list();
	}

	@Override
	public boolean recordEscalation(UUID orderId, UUID testId, int version, int level, Instant at) {
		return jdbc.sql("""
				INSERT INTO laboratory.escalations (order_id, test_id, version, level, recorded_at)
				VALUES (:o, :t, :v, :level, :at) ON CONFLICT DO NOTHING""")
				.param("o", orderId).param("t", testId).param("v", version).param("level", level)
				.param("at", Timestamp.from(at)).update() == 1;
	}

	@Override
	public List<LabOrder> awaitingAcknowledgement(UUID orderedBy) {
		// Since when this referral has had a critical result nobody has acknowledged; null if it has none.
		String waitingSince = """
				(SELECT min(a.authorised_at) FROM laboratory.authorisations a WHERE a.order_id = o.id AND %s)"""
				.formatted(UNSEEN_CRITICAL);
		// No row limit: a result left off this list is one that nobody may ever acknowledge.
		return jdbc.sql(ORDER + "WHERE o.ordered_by = :id AND " + waitingSince + " IS NOT NULL ORDER BY " + waitingSince
				+ ", o.id").param("id", orderedBy).query((rs, n) -> head(rs)).list().stream().map(this::filled).toList();
	}
}
