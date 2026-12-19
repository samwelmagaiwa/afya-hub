package tz.healthcare.modules.appointment.infrastructure.persistence.adapter;

import java.sql.ResultSet;
import java.sql.SQLException;
import java.sql.Timestamp;
import java.time.Instant;
import java.util.List;
import java.util.Optional;
import java.util.Set;
import java.util.UUID;
import java.util.stream.Collectors;

import org.springframework.beans.factory.annotation.Qualifier;
import org.springframework.dao.DataIntegrityViolationException;
import org.springframework.dao.DuplicateKeyException;
import org.springframework.jdbc.core.simple.JdbcClient;
import org.springframework.stereotype.Repository;

import tz.healthcare.modules.appointment.domain.enums.AppointmentStatus;
import tz.healthcare.modules.appointment.domain.model.Appointment;
import tz.healthcare.modules.appointment.domain.model.Price;
import tz.healthcare.modules.appointment.domain.model.Slot;
import tz.healthcare.modules.appointment.domain.repository.AppointmentRepository;
import tz.healthcare.shared.error.DomainExceptions.Conflict;
import tz.healthcare.shared.idempotency.IdempotencyKey;
import tz.healthcare.shared.model.NotificationKind;
import tz.healthcare.shared.model.ServiceFamily;
import tz.healthcare.shared.model.ServiceMode;

/** Slots and appointments on the appointments module's own database role. All values are bound parameters. */
@Repository
class JdbcAppointmentRepository implements AppointmentRepository {

	private static final String LIVE = "a.status NOT IN ('CANCELLED', 'EXPIRED')";
	private static final String SLOT_COLUMNS = "id, professional_id, professional_user_id, facility_id, family, mode, equipment_model, starts_at, ends_at, status, created_at, service_amount, travel_amount, consumables_amount";
	private static final String APPOINTMENT_COLUMNS = """
			id, slot_id, patient_id, subject_id, subject_public_id, subject_relationship, professional_id, facility_id,
			provider_name, facility_name, facility_address, family, mode, starts_at, ends_at, status, status_reason,
			created_at, updated_at, patient_user_id, provider_user_id, equipment_model, visit_address_enc, rescheduled_from,
			reschedule_count, price_service, price_travel, price_consumables, payment_due_at""";

	private final JdbcClient jdbc;

	JdbcAppointmentRepository(@Qualifier("appointmentsJdbc") JdbcClient jdbc) {
		this.jdbc = jdbc;
	}

	@Override
	public Optional<IdempotencyKey.Stored> findIdempotent(UUID userId, String key) {
		return jdbc.sql("SELECT request_hash, resource_id FROM appointments.idempotency_keys WHERE user_id = :u AND idem_key = :k")
				.param("u", userId).param("k", key)
				.query((rs, n) -> new IdempotencyKey.Stored(rs.getString("request_hash"), rs.getObject("resource_id", UUID.class)))
				.optional();
	}

	@Override
	public void storeIdempotent(UUID userId, String key, String requestHash, UUID resourceId, Instant at) {
		try {
			jdbc.sql("INSERT INTO appointments.idempotency_keys (user_id, idem_key, request_hash, resource_id, created_at) "
					+ "VALUES (:u, :k, :h, :r, :at)").param("u", userId).param("k", key).param("h", requestHash)
					.param("r", resourceId).param("at", Timestamp.from(at)).update();
		}
		catch (DuplicateKeyException ex) {
			throw new Conflict("The same request is already being processed. Retry shortly.");
		}
	}

	// ---- slots ----

	@Override
	public void insertSlots(List<Slot> slots) {
		try {
			for (Slot s : slots) {
				jdbc.sql("""
						INSERT INTO appointments.slots (id, professional_id, professional_user_id, facility_id, family, mode, equipment_model,
						                                starts_at, ends_at, status, created_at, service_amount, travel_amount,
						                                consumables_amount)
						VALUES (:id, :p, :pu, :f, :family, :mode, :equipment, :s, :e, 'OPEN', :c, :svc, :trv, :con)""")
						.param("svc", s.price().service()).param("trv", s.price().travel()).param("con", s.price().consumables())
						.param("id", s.id()).param("p", s.professionalId()).param("pu", s.professionalUserId())
						.param("f", s.facilityId()).param("family", s.family().name()).param("mode", s.mode().name())
						.param("equipment", s.equipmentModel())
						.param("s", Timestamp.from(s.startsAt())).param("e", Timestamp.from(s.endsAt()))
						.param("c", Timestamp.from(s.createdAt())).update();
			}
		}
		catch (DataIntegrityViolationException ex) {
			if (mentions(ex, "slots_professional_no_overlap")) {
				throw new Conflict("The period overlaps availability you have already published.");
			}
			throw ex;
		}
	}

	@Override
	public long countOpenFuture(UUID professionalId, Instant now) {
		return jdbc.sql("SELECT count(*) FROM appointments.slots WHERE professional_id = :p AND status = 'OPEN' AND ends_at > :now")
				.param("p", professionalId).param("now", Timestamp.from(now)).query(Long.class).single();
	}

	@Override
	public List<SlotRow> findProviderSlots(UUID professionalId, Instant from, Instant to, int limit) {
		return jdbc.sql("SELECT " + prefixed("s", SLOT_COLUMNS) + ", EXISTS (SELECT 1 FROM appointments.appointments a "
				+ "WHERE a.slot_id = s.id AND " + LIVE + ") AS booked FROM appointments.slots s "
				+ "WHERE s.professional_id = :p AND s.starts_at >= :from AND s.starts_at < :to "
				+ "ORDER BY s.starts_at, s.id LIMIT :limit")
				.param("p", professionalId).param("from", Timestamp.from(from)).param("to", Timestamp.from(to))
				.param("limit", limit).query((rs, n) -> new SlotRow(slot(rs), rs.getBoolean("booked"))).list();
	}

	@Override
	public List<Slot> findOpenSlots(UUID professionalId, UUID facilityId, ServiceMode mode, Instant from, Instant to,
			int limit) {
		return jdbc.sql("SELECT " + prefixed("s", SLOT_COLUMNS) + " FROM appointments.slots s "
				+ "WHERE s.professional_id = :p AND s.status = 'OPEN' AND s.starts_at >= :from AND s.starts_at < :to "
				+ "AND (CAST(:facility AS uuid) IS NULL OR s.facility_id = CAST(:facility AS uuid)) "
				+ "AND (CAST(:mode AS varchar) IS NULL OR s.mode = :mode) "
				+ "AND NOT EXISTS (SELECT 1 FROM appointments.appointments a WHERE a.slot_id = s.id AND " + LIVE + ") "
				+ "ORDER BY s.starts_at, s.id LIMIT :limit")
				.param("p", professionalId).param("from", Timestamp.from(from)).param("to", Timestamp.from(to))
				.param("facility", facilityId == null ? null : facilityId.toString())
				.param("mode", mode == null ? null : mode.name()).param("limit", limit)
				.query((rs, n) -> slot(rs)).list();
	}

	@Override
	public Optional<Slot> lockSlot(UUID slotId) {
		return jdbc.sql("SELECT " + SLOT_COLUMNS + " FROM appointments.slots WHERE id = :id FOR UPDATE")
				.param("id", slotId).query((rs, n) -> slot(rs)).optional();
	}

	@Override
	public boolean hasLiveAppointment(UUID slotId) {
		return jdbc.sql("SELECT EXISTS (SELECT 1 FROM appointments.appointments a WHERE a.slot_id = :s AND " + LIVE + ")")
				.param("s", slotId).query(Boolean.class).single();
	}

	@Override
	public boolean withdrawSlot(UUID slotId, UUID professionalId) {
		return jdbc.sql("UPDATE appointments.slots s SET status = 'WITHDRAWN' WHERE s.id = :id AND s.professional_id = :p "
				+ "AND s.status = 'OPEN' AND NOT EXISTS (SELECT 1 FROM appointments.appointments a WHERE a.slot_id = s.id AND "
				+ LIVE + ")").param("id", slotId).param("p", professionalId).update() == 1;
	}

	// ---- appointments ----

	@Override
	public void lockPatient(UUID patientId) {
		jdbc.sql("SELECT pg_advisory_xact_lock(hashtextextended(:k, 0))").param("k", "appointments.patient." + patientId)
				.query().singleRow();
	}

	@Override
	public long countLiveFuture(UUID patientId, Instant now) {
		return jdbc.sql("SELECT count(*) FROM appointments.appointments WHERE patient_id = :p "
				+ "AND status NOT IN ('COMPLETED', 'NO_SHOW', 'CANCELLED', 'EXPIRED') AND ends_at > :now")
				.param("p", patientId).param("now", Timestamp.from(now)).query(Long.class).single();
	}

	@Override
	public void insert(Appointment a) {
		try {
			jdbc.sql("INSERT INTO appointments.appointments (" + APPOINTMENT_COLUMNS + ") VALUES (:id, :slot, :patient, "
					+ ":subject, :subjectPublic, :relationship, :professional, :facility, :providerName, :facilityName, "
					+ ":facilityAddress, :family, :mode, :s, :e, :status, :reason, :c, :u, :patientUser, :providerUser, "
					+ ":equipment, :address, :from, :count, :priceService, :priceTravel, :priceConsumables, :due)")
					.param("priceService", a.price().service()).param("priceTravel", a.price().travel())
					.param("priceConsumables", a.price().consumables())
					.param("due", a.paymentDueAt() == null ? null : Timestamp.from(a.paymentDueAt()))
					.param("id", a.id()).param("slot", a.slotId()).param("patient", a.patientId())
					.param("subject", a.subjectId()).param("subjectPublic", a.subjectPublicId())
					.param("relationship", a.subjectRelationship()).param("professional", a.professionalId())
					.param("facility", a.facilityId()).param("providerName", a.providerName())
					.param("facilityName", a.facilityName()).param("facilityAddress", a.facilityAddress())
					.param("family", a.family().name()).param("mode", a.mode().name())
					.param("s", Timestamp.from(a.startsAt())).param("e", Timestamp.from(a.endsAt()))
					.param("status", a.status().name()).param("reason", a.statusReason())
					.param("c", Timestamp.from(a.createdAt())).param("u", Timestamp.from(a.updatedAt()))
					.param("patientUser", a.patientUserId()).param("providerUser", a.providerUserId())
					.param("equipment", a.equipmentModel()).param("address", a.visitAddressEnc())
					.param("from", a.rescheduledFrom()).param("count", a.rescheduleCount()).update();
		}
		catch (DataIntegrityViolationException ex) {
			if (mentions(ex, "appointments_one_live_per_slot")) {
				throw new Conflict("This slot is no longer available.");
			}
			if (mentions(ex, "appointments_subject_no_overlap")) {
				throw new Conflict("There is already an appointment at that time.");
			}
			throw ex;
		}
	}

	@Override
	public Optional<Appointment> find(UUID id) {
		return jdbc.sql("SELECT " + APPOINTMENT_COLUMNS + " FROM appointments.appointments WHERE id = :id")
				.param("id", id).query((rs, n) -> appointment(rs)).optional();
	}

	@Override
	public List<Appointment> findByPatient(UUID patientId, AppointmentStatus status, Instant from, Instant to,
			int limit) {
		return list("patient_id", patientId, status, from, to, limit);
	}

	@Override
	public List<Appointment> findByProfessional(UUID professionalId, AppointmentStatus status, Instant from,
			Instant to, int limit) {
		return list("professional_id", professionalId, status, from, to, limit);
	}

	@Override
	public List<Appointment> findByFacility(UUID facilityId, AppointmentStatus status, Instant from, Instant to,
			int limit) {
		return list("facility_id", facilityId, status, from, to, limit);
	}

	/** The column name is one of three constants above, never request data. */
	private List<Appointment> list(String ownerColumn, UUID owner, AppointmentStatus status, Instant from, Instant to,
			int limit) {
		return jdbc.sql("SELECT " + APPOINTMENT_COLUMNS + " FROM appointments.appointments WHERE " + ownerColumn
				+ " = :owner AND starts_at >= :from AND starts_at < :to AND (CAST(:status AS varchar) IS NULL OR status = :status) "
				+ "ORDER BY starts_at DESC, id LIMIT :limit")
				.param("owner", owner).param("from", Timestamp.from(from)).param("to", Timestamp.from(to))
				.param("status", status == null ? null : status.name()).param("limit", limit)
				.query((rs, n) -> appointment(rs)).list();
	}

	@Override
	public boolean transition(UUID id, Set<AppointmentStatus> from, AppointmentStatus to, String reason, Instant at) {
		return transition(id, from, to, reason, at, null);
	}

	@Override
	public boolean transition(UUID id, Set<AppointmentStatus> from, AppointmentStatus to, String reason, Instant at,
			Instant paymentDueAt) {
		return jdbc.sql("UPDATE appointments.appointments SET status = :to, status_reason = :reason, updated_at = :at, "
				+ "payment_due_at = COALESCE(:due, payment_due_at), "
				+ "visit_address_enc = CASE WHEN :to IN ('COMPLETED', 'NO_SHOW', 'CANCELLED', 'EXPIRED') THEN NULL "
				+ "ELSE visit_address_enc END WHERE id = :id AND status IN (:from)").param("to", to.name()).param("reason", reason)
				.param("due", paymentDueAt == null ? null : Timestamp.from(paymentDueAt))
				.param("at", Timestamp.from(at)).param("id", id)
				.param("from", from.stream().map(Enum::name).collect(Collectors.toList())).update() == 1;
	}

	@Override
	public Optional<Instant> completedAt(UUID appointmentId) {
		return jdbc.sql("SELECT max(h.at) FROM appointments.appointment_status_history h JOIN appointments.appointments a "
				+ "ON a.id = h.appointment_id WHERE h.appointment_id = :a AND h.to_status = 'COMPLETED' AND a.status = 'COMPLETED'")
				.param("a", appointmentId).query((rs, n) -> rs.getTimestamp(1) == null ? null : rs.getTimestamp(1).toInstant())
				.optional().filter(i -> i != null);
	}

	@Override
	public void appendHistory(UUID appointmentId, AppointmentStatus from, AppointmentStatus to, String actorKind,
			UUID actorUserId, String reason, Instant at) {
		jdbc.sql("INSERT INTO appointments.appointment_status_history (appointment_id, from_status, to_status, actor_kind, "
				+ "actor_user_id, reason, at) VALUES (:a, :from, :to, :kind, :actor, :reason, :at)")
				.param("a", appointmentId).param("from", from == null ? null : from.name()).param("to", to.name())
				.param("kind", actorKind).param("actor", actorUserId).param("reason", reason)
				.param("at", Timestamp.from(at)).update();
	}

	@Override
	public int expireOverdue(Instant now, Instant requestsCreatedBefore, Instant rescheduleAskedBefore) {
		return expire("PENDING_PROVIDER", "(created_at < :before OR starts_at <= :now)", "NO_RESPONSE", now,
				requestsCreatedBefore)
				+ expire("RESCHEDULE_REQUESTED", "(updated_at < :before OR starts_at <= :now)", "NO_RESPONSE", now,
						rescheduleAskedBefore)
				+ expire("AWAITING_PAYMENT", "(payment_due_at <= :now OR starts_at <= :now)", "PAYMENT_NOT_MADE", now, now);
	}

	/** The condition and the reason are constants above, never request data. */
	private int expire(String from, String condition, String reason, Instant now, Instant before) {
		return jdbc.sql("""
				WITH expired AS (
				  UPDATE appointments.appointments SET status = 'EXPIRED', status_reason = '%s', updated_at = :now,
				         visit_address_enc = NULL
				   WHERE status = '%s' AND %s
				  RETURNING id, patient_user_id, provider_user_id),
				history AS (
				  INSERT INTO appointments.appointment_status_history (appointment_id, from_status, to_status, actor_kind, reason, at)
				  SELECT id, '%s', 'EXPIRED', 'SYSTEM', '%s', :now FROM expired)
				INSERT INTO appointments.outbox (recipient_user_id, kind, appointment_id, created_at)
				SELECT u.user_id, 'APPOINTMENT_EXPIRED', e.id, :now FROM expired e
				  CROSS JOIN LATERAL (VALUES (e.patient_user_id), (e.provider_user_id)) AS u(user_id)"""
				.formatted(reason, from, condition, from, reason))
				.param("now", Timestamp.from(now)).param("before", Timestamp.from(before)).update() / 2;
	}

	@Override
	public int queueReminders(Instant now, Instant horizon) {
		return jdbc.sql("""
				WITH due AS (
				  UPDATE appointments.appointments SET reminder_sent_at = :now
				   WHERE status = 'CONFIRMED' AND reminder_sent_at IS NULL AND starts_at > :now AND starts_at <= :horizon
				  RETURNING id, patient_user_id)
				INSERT INTO appointments.outbox (recipient_user_id, kind, appointment_id, created_at)
				SELECT patient_user_id, 'APPOINTMENT_REMINDER', id, :now FROM due""")
				.param("now", Timestamp.from(now)).param("horizon", Timestamp.from(horizon)).update();
	}

	// ---- outbox ----

	@Override
	public void enqueue(UUID recipientUserId, NotificationKind kind, UUID appointmentId, Instant at) {
		jdbc.sql("INSERT INTO appointments.outbox (recipient_user_id, kind, appointment_id, created_at) VALUES (:u, :k, :a, :at)")
				.param("u", recipientUserId).param("k", kind.name()).param("a", appointmentId)
				.param("at", Timestamp.from(at)).update();
	}

	@Override
	public List<OutboxRow> claimPending(int limit) {
		return jdbc.sql("SELECT id, recipient_user_id, kind, appointment_id FROM appointments.outbox "
				+ "WHERE status = 'PENDING' ORDER BY id LIMIT :limit FOR UPDATE SKIP LOCKED").param("limit", limit)
				.query((rs, n) -> new OutboxRow(rs.getLong("id"), rs.getObject("recipient_user_id", UUID.class),
						rs.getString("kind"), rs.getObject("appointment_id", UUID.class)))
				.list();
	}

	@Override
	public void markSent(long id, Instant at) {
		jdbc.sql("UPDATE appointments.outbox SET status = 'SENT', sent_at = :at WHERE id = :id")
				.param("at", Timestamp.from(at)).param("id", id).update();
	}

	@Override
	public boolean markFailed(long id, int maxAttempts) {
		return jdbc.sql("UPDATE appointments.outbox SET attempts = attempts + 1, "
				+ "status = CASE WHEN attempts + 1 >= :max THEN 'DEAD' ELSE status END WHERE id = :id "
				+ "RETURNING status = 'DEAD'").param("max", maxAttempts).param("id", id).query(Boolean.class).single();
	}

	@Override
	public int purgeSent(Instant cutoff) {
		return jdbc.sql("DELETE FROM appointments.outbox WHERE status = 'SENT' AND sent_at < :c")
				.param("c", Timestamp.from(cutoff)).update();
	}

	// ---- mapping ----

	private static boolean mentions(Exception ex, String constraint) {
		for (Throwable t = ex; t != null; t = t.getCause()) {
			if (t.getMessage() != null && t.getMessage().contains(constraint)) {
				return true;
			}
		}
		return false;
	}

	/** Prefixes each column of a constant list with a table alias. */
	private static String prefixed(String alias, String columns) {
		return java.util.Arrays.stream(columns.split(",")).map(c -> alias + "." + c.strip())
				.collect(Collectors.joining(", "));
	}

	private static Slot slot(ResultSet rs) throws SQLException {
		return new Slot(rs.getObject("id", UUID.class), rs.getObject("professional_id", UUID.class),
				rs.getObject("professional_user_id", UUID.class), rs.getObject("facility_id", UUID.class),
				ServiceFamily.valueOf(rs.getString("family")), ServiceMode.valueOf(rs.getString("mode")),
				rs.getString("equipment_model"), rs.getTimestamp("starts_at").toInstant(),
				rs.getTimestamp("ends_at").toInstant(), rs.getString("status"), rs.getTimestamp("created_at").toInstant(),
				new Price(rs.getLong("service_amount"), rs.getLong("travel_amount"), rs.getLong("consumables_amount")));
	}

	private static Appointment appointment(ResultSet rs) throws SQLException {
		return new Appointment(rs.getObject("id", UUID.class), rs.getObject("slot_id", UUID.class),
				rs.getObject("patient_id", UUID.class), rs.getObject("subject_id", UUID.class),
				rs.getString("subject_public_id"), rs.getString("subject_relationship"),
				rs.getObject("professional_id", UUID.class), rs.getObject("facility_id", UUID.class),
				rs.getString("provider_name"), rs.getString("facility_name"), rs.getString("facility_address"),
				ServiceFamily.valueOf(rs.getString("family")), ServiceMode.valueOf(rs.getString("mode")),
				rs.getTimestamp("starts_at").toInstant(), rs.getTimestamp("ends_at").toInstant(),
				AppointmentStatus.valueOf(rs.getString("status")), rs.getString("status_reason"),
				rs.getTimestamp("created_at").toInstant(), rs.getTimestamp("updated_at").toInstant(),
				rs.getObject("patient_user_id", UUID.class), rs.getObject("provider_user_id", UUID.class),
				rs.getString("equipment_model"), rs.getString("visit_address_enc"),
				rs.getObject("rescheduled_from", UUID.class), rs.getInt("reschedule_count"),
				new Price(rs.getLong("price_service"), rs.getLong("price_travel"), rs.getLong("price_consumables")),
				rs.getTimestamp("payment_due_at") == null ? null : rs.getTimestamp("payment_due_at").toInstant());
	}
}
