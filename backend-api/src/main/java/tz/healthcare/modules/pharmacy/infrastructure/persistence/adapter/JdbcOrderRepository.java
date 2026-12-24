package tz.healthcare.modules.pharmacy.infrastructure.persistence.adapter;

import java.sql.Date;
import java.sql.ResultSet;
import java.sql.SQLException;
import java.sql.Timestamp;
import java.time.Instant;
import java.time.LocalDate;
import java.util.ArrayList;
import java.util.HashMap;
import java.util.List;
import java.util.Map;
import java.util.Optional;
import java.util.UUID;

import org.springframework.beans.factory.annotation.Qualifier;
import org.springframework.jdbc.core.simple.JdbcClient;
import org.springframework.stereotype.Repository;

import tz.healthcare.modules.pharmacy.domain.model.Order;
import tz.healthcare.modules.pharmacy.domain.repository.OrderRepository;

/** Orders on the pharmacy module's own database role. Insert and select only, apart from the shelf figures. */
@Repository
class JdbcOrderRepository implements OrderRepository {

	private static final String ORDER = """
			SELECT o.id, o.patient_user_id, o.patient_id, o.patient_public_id, o.facility_id, o.share_id, o.fulfilment,
			       o.delivery_enc, o.created_at FROM pharmacy.orders o""";

	private final JdbcClient jdbc;

	JdbcOrderRepository(@Qualifier("pharmacyJdbc") JdbcClient jdbc) {
		this.jdbc = jdbc;
	}

	@Override
	public void lock(String key) {
		jdbc.sql("SELECT pg_advisory_xact_lock(hashtextextended(:key, 0))").param("key", "pharmacy.order|" + key)
				.query((rs, n) -> n).list();
	}

	@Override
	public void insert(Order o) {
		jdbc.sql("""
				INSERT INTO pharmacy.orders (id, patient_user_id, patient_id, patient_public_id, facility_id, share_id,
				    fulfilment, delivery_enc, created_at)
				VALUES (:id, :user, :patient, :publicId, :facility, :share, :fulfilment, :delivery, :at)""")
				.param("id", o.id()).param("user", o.patientUserId()).param("patient", o.patientId())
				.param("publicId", o.patientPublicId()).param("facility", o.facilityId()).param("share", o.shareId())
				.param("fulfilment", o.delivery() ? "DELIVERY" : "PICKUP").param("delivery", o.deliveryEnc())
				.param("at", Timestamp.from(o.createdAt())).update();
		for (Order.Item i : o.items()) {
			jdbc.sql("INSERT INTO pharmacy.order_lines (order_id, line_no, medicine_id, quantity) VALUES (:o, :l, :m, :q)")
					.param("o", o.id()).param("l", i.line()).param("m", i.medicineId()).param("q", i.quantity()).update();
		}
	}

	@Override
	public Optional<Order> find(UUID id) {
		return jdbc.sql(ORDER + " WHERE o.id = :id").param("id", id).query((rs, n) -> head(rs)).optional().map(this::filled);
	}

	@Override
	public List<Order> ofPatient(UUID patientUserId, int limit) {
		return jdbc.sql(ORDER + " WHERE o.patient_user_id = :u ORDER BY o.created_at DESC, o.id LIMIT :limit")
				.param("u", patientUserId).param("limit", limit).query((rs, n) -> head(rs)).list().stream().map(this::filled)
				.toList();
	}

	@Override
	public List<Order> unfinishedOfPatient(UUID patientUserId, Instant createdAfter) {
		return jdbc.sql(ORDER + "\n" + """
				 WHERE o.patient_user_id = :u AND o.created_at > :after
				   AND NOT EXISTS (SELECT 1 FROM pharmacy.order_events e
				                    WHERE e.order_id = o.id AND e.event IN ('COMPLETED', 'CANCELLED', 'REJECTED'))""")
				.param("u", patientUserId).param("after", Timestamp.from(createdAfter))
				.query((rs, n) -> head(rs)).list().stream().map(this::filled).toList();
	}

	@Override
	public List<Order> unfinishedOfFacility(UUID facilityId, Instant createdAfter, int limit) {
		return jdbc.sql(ORDER + "\n" + """
				 WHERE o.facility_id = :f AND o.created_at > :after
				   AND NOT EXISTS (SELECT 1 FROM pharmacy.order_events e
				                    WHERE e.order_id = o.id AND e.event IN ('COMPLETED', 'CANCELLED', 'REJECTED'))
				 ORDER BY o.created_at DESC, o.id LIMIT :limit""")
				.param("f", facilityId).param("after", Timestamp.from(createdAfter)).param("limit", limit)
				.query((rs, n) -> head(rs)).list().stream().map(this::filled).toList();
	}

	@Override
	public boolean recordEvent(UUID orderId, String event, UUID by, Instant at, String reason) {
		return jdbc.sql("""
				INSERT INTO pharmacy.order_events (order_id, event, recorded_by, recorded_at, reason)
				VALUES (:o, :event, :by, :at, :reason) ON CONFLICT DO NOTHING""")
				.param("o", orderId).param("event", event).param("by", by).param("at", Timestamp.from(at))
				.param("reason", reason).update() == 1;
	}

	@Override
	public void insertQuote(UUID orderId, int line, int quantity, int unitPriceTzs) {
		jdbc.sql("INSERT INTO pharmacy.order_quotes (order_id, line_no, quantity, unit_price_tzs) VALUES (:o, :l, :q, :p)")
				.param("o", orderId).param("l", line).param("q", quantity).param("p", unitPriceTzs).update();
	}

	@Override
	public List<Batch> freeBatches(UUID facilityId, UUID medicineId, LocalDate today, Instant confirmedAfter, Instant now) {
		return jdbc.sql("""
				SELECT s.batch_number, s.unit_price_tzs, s.quantity - coalesce((
				           SELECT sum(r.quantity) FROM pharmacy.reservations r
				            WHERE r.facility_id = s.facility_id AND r.medicine_id = s.medicine_id
				              AND r.batch_number = s.batch_number AND r.expires_at > :now
				              AND NOT EXISTS (SELECT 1 FROM pharmacy.order_events e
				                               WHERE e.order_id = r.order_id AND e.event IN ('COMPLETED', 'CANCELLED'))), 0) AS free
				FROM pharmacy.stock s
				WHERE s.facility_id = :f AND s.medicine_id = :m AND s.quantity > 0 AND s.expiry_date >= :today
				  AND s.verified_at > :after
				  AND NOT EXISTS (SELECT 1 FROM pharmacy.medicine_recalls c
				                   WHERE c.medicine_id = s.medicine_id AND c.batch_key = s.batch_key)
				ORDER BY s.expiry_date, s.batch_number""")
				.param("f", facilityId).param("m", medicineId).param("today", Date.valueOf(today))
				.param("after", Timestamp.from(confirmedAfter)).param("now", Timestamp.from(now))
				.query((rs, n) -> new Batch(rs.getString("batch_number"), (int) Math.max(0, rs.getLong("free")),
						rs.getInt("unit_price_tzs")))
				.list().stream().filter(b -> b.free() > 0).toList();
	}

	@Override
	public void reserve(UUID orderId, UUID facilityId, UUID medicineId, String batchNumber, int quantity, Instant expiresAt) {
		jdbc.sql("""
				INSERT INTO pharmacy.reservations (order_id, facility_id, medicine_id, batch_number, quantity, expires_at)
				VALUES (:o, :f, :m, :batch, :q, :expires)""")
				.param("o", orderId).param("f", facilityId).param("m", medicineId).param("batch", batchNumber)
				.param("q", quantity).param("expires", Timestamp.from(expiresAt)).update();
	}

	@Override
	public List<Held> held(UUID orderId) {
		return jdbc.sql("""
				SELECT medicine_id, batch_number, quantity FROM pharmacy.reservations WHERE order_id = :o
				ORDER BY medicine_id, batch_number""")
				.param("o", orderId)
				.query((rs, n) -> new Held(rs.getObject("medicine_id", UUID.class), rs.getString("batch_number"),
						rs.getInt("quantity")))
				.list();
	}

	@Override
	public boolean heldStockUnusable(UUID orderId, LocalDate today) {
		return jdbc.sql("""
				SELECT EXISTS (
				  SELECT 1 FROM pharmacy.reservations r
				  JOIN pharmacy.stock s ON s.facility_id = r.facility_id AND s.medicine_id = r.medicine_id
				                       AND s.batch_number = r.batch_number
				  WHERE r.order_id = :o AND (s.expiry_date < :today
				        OR EXISTS (SELECT 1 FROM pharmacy.medicine_recalls c
				                    WHERE c.medicine_id = s.medicine_id AND c.batch_key = s.batch_key)
				        OR EXISTS (SELECT 1 FROM pharmacy.medicine_events w
				                    WHERE w.medicine_id = s.medicine_id AND w.event = 'WITHDRAWN')))""")
				.param("o", orderId).param("today", Date.valueOf(today)).query(Boolean.class).single();
	}

	@Override
	public void deduct(UUID facilityId, UUID medicineId, String batchNumber, int quantity, UUID by, Instant at) {
		// verified_at is left alone: this is arithmetic, not the pharmacy confirming its shelf.
		jdbc.sql("""
				UPDATE pharmacy.stock SET quantity = greatest(quantity - :q, 0)
				WHERE facility_id = :f AND medicine_id = :m AND batch_number = :batch""")
				.param("q", quantity).param("f", facilityId).param("m", medicineId).param("batch", batchNumber).update();
		jdbc.sql("""
				INSERT INTO pharmacy.stock_changes (facility_id, medicine_id, batch_number, expiry_date, quantity,
				    unit_price_tzs, changed_by, changed_at)
				SELECT facility_id, medicine_id, batch_number, expiry_date, quantity, unit_price_tzs, :by, :at
				FROM pharmacy.stock WHERE facility_id = :f AND medicine_id = :m AND batch_number = :batch""")
				.param("by", by).param("at", Timestamp.from(at)).param("f", facilityId).param("m", medicineId)
				.param("batch", batchNumber).update();
	}

	@Override
	public void insertCode(UUID orderId, String codeEnc) {
		jdbc.sql("INSERT INTO pharmacy.order_codes (order_id, code_enc) VALUES (:o, :c)").param("o", orderId)
				.param("c", codeEnc).update();
	}

	@Override
	public Optional<String> code(UUID orderId) {
		return jdbc.sql("SELECT code_enc FROM pharmacy.order_codes WHERE order_id = :o").param("o", orderId)
				.query(String.class).optional();
	}

	@Override
	public int codeFailures(UUID orderId) {
		return jdbc.sql("SELECT count(*) FROM pharmacy.order_code_failures WHERE order_id = :o").param("o", orderId)
				.query(Integer.class).single();
	}

	@Override
	public void insertCodeFailure(UUID orderId, UUID by, Instant at) {
		jdbc.sql("INSERT INTO pharmacy.order_code_failures (order_id, tried_by, tried_at) VALUES (:o, :by, :at)")
				.param("o", orderId).param("by", by).param("at", Timestamp.from(at)).update();
	}

	private Order filled(Order head) {
		List<Order.Item> items = new ArrayList<>(jdbc.sql("""
				SELECT l.line_no, l.medicine_id, l.quantity, q.quantity AS accepted, q.unit_price_tzs
				FROM pharmacy.order_lines l
				LEFT JOIN pharmacy.order_quotes q ON q.order_id = l.order_id AND q.line_no = l.line_no
				WHERE l.order_id = :o ORDER BY l.line_no""")
				.param("o", head.id())
				.query((rs, n) -> new Order.Item(rs.getInt("line_no"), rs.getObject("medicine_id", UUID.class),
						rs.getInt("quantity"), rs.getObject("accepted", Integer.class),
						rs.getObject("unit_price_tzs", Integer.class)))
				.list());
		Map<String, Order.Event> events = new HashMap<>();
		jdbc.sql("SELECT event, recorded_by, recorded_at, reason FROM pharmacy.order_events WHERE order_id = :o")
				.param("o", head.id())
				.query((rs, n) -> events.put(rs.getString("event"), new Order.Event(rs.getObject("recorded_by", UUID.class),
						rs.getTimestamp("recorded_at").toInstant(), rs.getString("reason"))))
				.list();
		return new Order(head.id(), head.patientUserId(), head.patientId(), head.patientPublicId(), head.facilityId(),
				head.shareId(), head.delivery(), head.deliveryEnc(), head.createdAt(), items, events);
	}

	private static Order head(ResultSet rs) throws SQLException {
		return new Order(rs.getObject("id", UUID.class), rs.getObject("patient_user_id", UUID.class),
				rs.getObject("patient_id", UUID.class), rs.getString("patient_public_id"),
				rs.getObject("facility_id", UUID.class), rs.getObject("share_id", UUID.class),
				"DELIVERY".equals(rs.getString("fulfilment")), rs.getString("delivery_enc"),
				rs.getTimestamp("created_at").toInstant(), List.of(), Map.of());
	}
}
