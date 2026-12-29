package tz.healthcare.modules.radiology.infrastructure.persistence.adapter;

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

import tz.healthcare.modules.radiology.domain.model.Examination;
import tz.healthcare.modules.radiology.domain.model.ImagingOrder;
import tz.healthcare.modules.radiology.domain.repository.RadiologyRepository;

/** Radiology data on the module's own database role. All values are bound parameters. */
@Repository
class JdbcRadiologyRepository implements RadiologyRepository {

	private static final String EXAMINATION = """
			SELECT e.id, e.code, e.name, e.modality, e.preparation, e.created_by, e.created_at,
			       CASE WHEN w.examination_id IS NOT NULL THEN 'WITHDRAWN' WHEN a.examination_id IS NOT NULL THEN 'ACTIVE'
			            ELSE 'DRAFT' END AS status
			FROM radiology.examinations e
			LEFT JOIN radiology.examination_events a ON a.examination_id = e.id AND a.event = 'APPROVED'
			LEFT JOIN radiology.examination_events w ON w.examination_id = e.id AND w.event = 'WITHDRAWN'
			""";

	private static final String ORDER = """
			SELECT o.id, o.encounter_id, o.patient_id, o.subject_id, o.patient_public_id, o.facility_id, o.examination_id,
			       o.ordered_by, o.professional_id, o.clinician_name, o.created_at,
			       EXISTS (SELECT 1 FROM radiology.cancellations c WHERE c.order_id = o.id) AS cancelled,
			       (SELECT s.scheduled_for FROM radiology.schedules s WHERE s.order_id = o.id
			        ORDER BY s.recorded_at DESC, s.id LIMIT 1) AS scheduled_for,
			       (SELECT p.performed_at FROM radiology.performances p WHERE p.order_id = o.id) AS performed_at
			FROM radiology.orders o
			""";

	/** True of a report {@code a} that is the one in force, critical and not acknowledged. */
	private static final String UNSEEN_CRITICAL = """
			a.critical
			AND a.version = (SELECT max(b.version) FROM radiology.reports b WHERE b.order_id = a.order_id)
			AND NOT EXISTS (SELECT 1 FROM radiology.acknowledgements k
			     WHERE k.order_id = a.order_id AND k.version = a.version)""";

	/** True of a referral {@code o} with no report yet, or an unseen critical report. */
	private static final String OPEN_WORK = """
			(NOT EXISTS (SELECT 1 FROM radiology.reports r WHERE r.order_id = o.id)
			 OR EXISTS (SELECT 1 FROM radiology.reports a WHERE a.order_id = o.id AND %s))""".formatted(UNSEEN_CRITICAL);

	private final JdbcClient jdbc;

	JdbcRadiologyRepository(@Qualifier("radiologyJdbc") JdbcClient jdbc) {
		this.jdbc = jdbc;
	}

	@Override
	public void lock(UUID id) {
		jdbc.sql("SELECT pg_advisory_xact_lock(hashtextextended(:key, 0))").param("key", "radiology|" + id)
				.query((rs, n) -> n).list();
	}

	@Override
	public boolean insertExamination(Examination e) {
		return jdbc.sql("""
				INSERT INTO radiology.examinations (id, code, name, modality, preparation, created_by, created_at)
				VALUES (:id, :code, :name, :modality, :preparation, :by, :at) ON CONFLICT DO NOTHING""")
				.param("id", e.id()).param("code", e.code()).param("name", e.name()).param("modality", e.modality())
				.param("preparation", e.preparation()).param("by", e.createdBy()).param("at", Timestamp.from(e.createdAt()))
				.update() == 1;
	}

	@Override
	public Optional<Examination> findExamination(UUID id) {
		return jdbc.sql(EXAMINATION + "WHERE e.id = :id").param("id", id).query((rs, n) -> examination(rs)).optional();
	}

	@Override
	public List<Examination> examinations(String status, int limit) {
		return jdbc.sql("SELECT * FROM (" + EXAMINATION + ") x WHERE cast(:status AS text) IS NULL OR x.status = :status "
				+ "ORDER BY x.name, x.id LIMIT :limit").param("status", status).param("limit", limit)
				.query((rs, n) -> examination(rs)).list();
	}

	@Override
	public boolean recordExaminationEvent(UUID examinationId, String event, UUID by, Instant at) {
		return jdbc.sql("""
				INSERT INTO radiology.examination_events (examination_id, event, recorded_by, recorded_at)
				VALUES (:e, :event, :by, :at) ON CONFLICT DO NOTHING""")
				.param("e", examinationId).param("event", event).param("by", by).param("at", Timestamp.from(at)).update() == 1;
	}

	@Override
	public void saveOffering(UUID facilityId, UUID examinationId, int priceTzs, boolean offered, UUID by, Instant at) {
		jdbc.sql("""
				INSERT INTO radiology.centre_examinations (facility_id, examination_id, price_tzs, offered, updated_by,
				    updated_at)
				VALUES (:f, :e, :price, :offered, :by, :at)
				ON CONFLICT (facility_id, examination_id) DO UPDATE SET price_tzs = excluded.price_tzs,
				    offered = excluded.offered, updated_by = excluded.updated_by, updated_at = excluded.updated_at""")
				.param("f", facilityId).param("e", examinationId).param("price", priceTzs).param("offered", offered)
				.param("by", by).param("at", Timestamp.from(at)).update();
	}

	@Override
	public List<Offering> offerings(UUID facilityId) {
		return jdbc.sql("SELECT x.*, c.price_tzs, c.offered FROM radiology.centre_examinations c JOIN (" + EXAMINATION
				+ ") x ON x.id = c.examination_id WHERE c.facility_id = :f ORDER BY x.name, x.id LIMIT 500")
				.param("f", facilityId)
				.query((rs, n) -> new Offering(examination(rs), rs.getInt("price_tzs"), rs.getBoolean("offered"))).list();
	}

	@Override
	public void insertOrder(ImagingOrder o) {
		jdbc.sql("""
				INSERT INTO radiology.orders (id, encounter_id, patient_id, subject_id, patient_public_id, facility_id,
				    examination_id, ordered_by, professional_id, clinician_name, created_at)
				VALUES (:id, :encounter, :patient, :subject, :publicId, :facility, :examination, :by, :professional, :name,
				    :at)""")
				.param("id", o.id()).param("encounter", o.encounterId()).param("patient", o.patientId())
				.param("subject", o.subjectId()).param("publicId", o.patientPublicId()).param("facility", o.facilityId())
				.param("examination", o.examinationId()).param("by", o.orderedBy()).param("professional", o.professionalId())
				.param("name", o.clinicianName()).param("at", Timestamp.from(o.createdAt())).update();
	}

	@Override
	public Optional<ImagingOrder> findOrder(UUID id) {
		return jdbc.sql(ORDER + "WHERE o.id = :id").param("id", id).query((rs, n) -> head(rs)).optional().map(this::filled);
	}

	@Override
	public List<ImagingOrder> ofEncounter(UUID encounterId) {
		return many("WHERE o.encounter_id = :id", encounterId, 50);
	}

	@Override
	public List<ImagingOrder> ofPatient(UUID patientId, int limit) {
		return many("WHERE o.patient_id = :id", patientId, limit);
	}

	@Override
	public List<ImagingOrder> workQueue(UUID facilityId, int openLimit, int finishedLimit) {
		// Asked for separately, so that finished referrals can never use up the room for work still to do.
		String here = "WHERE o.facility_id = :id AND NOT EXISTS (SELECT 1 FROM radiology.cancellations c"
				+ " WHERE c.order_id = o.id) AND ";
		return Stream.concat(many(here + OPEN_WORK, facilityId, openLimit).stream(),
				many(here + "NOT " + OPEN_WORK, facilityId, finishedLimit).stream()).toList();
	}

	private List<ImagingOrder> many(String where, UUID id, int limit) {
		return jdbc.sql(ORDER + where + " ORDER BY o.created_at DESC, o.id LIMIT :limit").param("id", id)
				.param("limit", limit).query((rs, n) -> head(rs)).list().stream().map(this::filled).toList();
	}

	@Override
	public void cancel(UUID orderId, UUID by, Instant at) {
		jdbc.sql("""
				INSERT INTO radiology.cancellations (order_id, cancelled_by, cancelled_at)
				VALUES (:o, :by, :at) ON CONFLICT DO NOTHING""")
				.param("o", orderId).param("by", by).param("at", Timestamp.from(at)).update();
	}

	@Override
	public void schedule(UUID orderId, Instant when, UUID by, Instant at) {
		jdbc.sql("""
				INSERT INTO radiology.schedules (id, order_id, scheduled_for, scheduled_by, recorded_at)
				VALUES (:id, :o, :when, :by, :at)""")
				.param("id", UUID.randomUUID()).param("o", orderId).param("when", Timestamp.from(when)).param("by", by)
				.param("at", Timestamp.from(at)).update();
	}

	@Override
	public boolean perform(UUID orderId, UUID by, Instant at) {
		return jdbc.sql("""
				INSERT INTO radiology.performances (order_id, performed_by, performed_at)
				VALUES (:o, :by, :at) ON CONFLICT DO NOTHING""")
				.param("o", orderId).param("by", by).param("at", Timestamp.from(at)).update() == 1;
	}

	@Override
	public void insertReport(UUID orderId, int version, String contentEnc, boolean critical, String correctionReason,
			UUID by, String reporterName, Instant at) {
		jdbc.sql("""
				INSERT INTO radiology.reports (order_id, version, content_enc, critical, correction_reason, reported_by,
				    reporter_name, reported_at)
				VALUES (:o, :v, :content, :critical, :reason, :by, :name, :at)""")
				.param("o", orderId).param("v", version).param("content", contentEnc).param("critical", critical)
				.param("reason", correctionReason).param("by", by).param("name", reporterName)
				.param("at", Timestamp.from(at)).update();
	}

	@Override
	public boolean acknowledge(UUID orderId, int version, UUID by, Instant at) {
		return jdbc.sql("""
				INSERT INTO radiology.acknowledgements (order_id, version, acknowledged_by, acknowledged_at)
				VALUES (:o, :v, :by, :at) ON CONFLICT DO NOTHING""")
				.param("o", orderId).param("v", version).param("by", by).param("at", Timestamp.from(at)).update() == 1;
	}

	private ImagingOrder filled(ImagingOrder h) {
		List<ImagingOrder.Report> reports = jdbc.sql("""
				SELECT r.version, r.content_enc, r.critical, r.correction_reason, r.reporter_name, r.reported_at,
				       k.acknowledged_at
				FROM radiology.reports r
				LEFT JOIN radiology.acknowledgements k USING (order_id, version)
				WHERE r.order_id = :o ORDER BY r.version""")
				.param("o", h.id())
				.query((rs, n) -> new ImagingOrder.Report(rs.getInt("version"), rs.getString("content_enc"),
						rs.getBoolean("critical"), rs.getString("correction_reason"), rs.getString("reporter_name"),
						rs.getTimestamp("reported_at").toInstant(), instant(rs, "acknowledged_at")))
				.list();
		return new ImagingOrder(h.id(), h.encounterId(), h.patientId(), h.subjectId(), h.patientPublicId(), h.facilityId(),
				h.examinationId(), h.orderedBy(), h.professionalId(), h.clinicianName(), h.createdAt(), h.cancelled(),
				h.scheduledFor(), h.performedAt(), reports);
	}

	private static Instant instant(ResultSet rs, String column) throws SQLException {
		Timestamp t = rs.getTimestamp(column);
		return t == null ? null : t.toInstant();
	}

	private static Examination examination(ResultSet rs) throws SQLException {
		return new Examination(rs.getObject("id", UUID.class), rs.getString("code"), rs.getString("name"),
				rs.getString("modality"), rs.getString("preparation"), rs.getObject("created_by", UUID.class),
				rs.getTimestamp("created_at").toInstant(), rs.getString("status"));
	}

	private static ImagingOrder head(ResultSet rs) throws SQLException {
		return new ImagingOrder(rs.getObject("id", UUID.class), rs.getObject("encounter_id", UUID.class),
				rs.getObject("patient_id", UUID.class), rs.getObject("subject_id", UUID.class),
				rs.getString("patient_public_id"), rs.getObject("facility_id", UUID.class),
				rs.getObject("examination_id", UUID.class), rs.getObject("ordered_by", UUID.class),
				rs.getObject("professional_id", UUID.class), rs.getString("clinician_name"),
				rs.getTimestamp("created_at").toInstant(), rs.getBoolean("cancelled"), instant(rs, "scheduled_for"),
				instant(rs, "performed_at"), List.of());
	}

	// ---- result notifications ----

	@Override
	public void enqueueNotification(String kind, UUID recipientUserId, UUID subjectId, Instant at) {
		jdbc.sql("INSERT INTO radiology.notification_outbox (kind, recipient_user_id, subject_id, created_at) "
				+ "VALUES (:k, :u, :s, :at)").param("k", kind).param("u", recipientUserId).param("s", subjectId)
				.param("at", Timestamp.from(at)).update();
	}

	@Override
	public List<OutboxRow> claimNotifications(int limit) {
		return jdbc.sql("SELECT id, kind, recipient_user_id, subject_id FROM radiology.notification_outbox "
				+ "WHERE sent_at IS NULL AND attempts < 10 ORDER BY id LIMIT :limit FOR UPDATE SKIP LOCKED").param("limit", limit)
				.query((rs, n) -> new OutboxRow(rs.getLong(1), rs.getString(2), rs.getObject(3, UUID.class),
						rs.getObject(4, UUID.class)))
				.list();
	}

	@Override
	public void markNotificationSent(long id, Instant at) {
		jdbc.sql("UPDATE radiology.notification_outbox SET sent_at = :at WHERE id = :id").param("at", Timestamp.from(at))
				.param("id", id).update();
	}

	@Override
	public void markNotificationFailed(long id) {
		jdbc.sql("UPDATE radiology.notification_outbox SET attempts = attempts + 1 WHERE id = :id").param("id", id).update();
	}

	@Override
	public int deleteNotificationsSentBefore(Instant before) {
		return jdbc.sql("DELETE FROM radiology.notification_outbox WHERE sent_at < :before")
				.param("before", Timestamp.from(before)).update();
	}

	@Override
	public List<Overdue> overdueCriticals(Instant before, int maxLevel, int limit) {
		return jdbc.sql("""
				SELECT a.order_id, a.version, o.ordered_by, a.reported_by, coalesce(e.level, 0) AS level
				FROM radiology.reports a
				JOIN radiology.orders o ON o.id = a.order_id
				LEFT JOIN LATERAL (SELECT max(x.level) AS level, max(x.recorded_at) AS last FROM radiology.escalations x
				     WHERE x.order_id = a.order_id AND x.version = a.version) e ON true
				WHERE a.critical
				  AND a.version = (SELECT max(b.version) FROM radiology.reports b WHERE b.order_id = a.order_id)
				  AND NOT EXISTS (SELECT 1 FROM radiology.acknowledgements k
				       WHERE k.order_id = a.order_id AND k.version = a.version)
				  AND coalesce(e.level, 0) < :max AND coalesce(e.last, a.reported_at) <= :before
				ORDER BY a.reported_at, a.order_id LIMIT :limit""").param("before", Timestamp.from(before)).param("max", maxLevel).param("limit", limit)
				.query((rs, n) -> new Overdue(rs.getObject("order_id", UUID.class), rs.getInt("version"), rs.getInt("level"),
						rs.getObject("ordered_by", UUID.class), rs.getObject("reported_by", UUID.class)))
				.list();
	}

	@Override
	public boolean recordEscalation(UUID orderId, int version, int level, Instant at) {
		return jdbc.sql("""
				INSERT INTO radiology.escalations (order_id, version, level, recorded_at)
				VALUES (:o, :v, :level, :at) ON CONFLICT DO NOTHING""")
				.param("o", orderId).param("v", version).param("level", level).param("at", Timestamp.from(at)).update() == 1;
	}

	@Override
	public List<ImagingOrder> awaitingAcknowledgement(UUID orderedBy) {
		// Since when this referral has had a critical report nobody has acknowledged; null if it has none.
		String waitingSince = """
				(SELECT min(a.reported_at) FROM radiology.reports a WHERE a.order_id = o.id AND %s)"""
				.formatted(UNSEEN_CRITICAL);
		// No row limit: a report left off this list is one that nobody may ever acknowledge.
		return jdbc.sql(ORDER + "WHERE o.ordered_by = :id AND " + waitingSince + " IS NOT NULL ORDER BY " + waitingSince
				+ ", o.id").param("id", orderedBy).query((rs, n) -> head(rs)).list().stream().map(this::filled).toList();
	}
}
