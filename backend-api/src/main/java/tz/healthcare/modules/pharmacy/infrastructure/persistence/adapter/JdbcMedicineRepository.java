package tz.healthcare.modules.pharmacy.infrastructure.persistence.adapter;

import java.sql.Date;
import java.sql.ResultSet;
import java.sql.SQLException;
import java.sql.Timestamp;
import java.time.Instant;
import java.time.LocalDate;
import java.util.Collection;
import java.util.List;
import java.util.Locale;
import java.util.Optional;
import java.util.UUID;

import org.springframework.beans.factory.annotation.Qualifier;
import org.springframework.jdbc.core.simple.JdbcClient;
import org.springframework.stereotype.Repository;

import tz.healthcare.modules.pharmacy.domain.enums.DosageForm;
import tz.healthcare.modules.pharmacy.domain.enums.MedicineStatus;
import tz.healthcare.modules.pharmacy.domain.model.Medicine;
import tz.healthcare.modules.pharmacy.domain.model.StockLine;
import tz.healthcare.modules.pharmacy.domain.repository.MedicineRepository;

/** Catalogue and stock on the pharmacy module's own database role. All values are bound parameters. */
@Repository
class JdbcMedicineRepository implements MedicineRepository {

	private static final String MEDICINE = """
			SELECT m.id, m.ingredient, m.brand, m.strength, m.dosage_form, m.pack_size, m.pack_unit, m.prescription_required,
			       m.controlled, m.restricted, m.created_by, m.created_at,
			       CASE WHEN w.medicine_id IS NOT NULL THEN 'WITHDRAWN' WHEN a.medicine_id IS NOT NULL THEN 'ACTIVE'
			            ELSE 'DRAFT' END AS status
			FROM pharmacy.medicines m
			LEFT JOIN pharmacy.medicine_events a ON a.medicine_id = m.id AND a.event = 'APPROVED'
			LEFT JOIN pharmacy.medicine_events w ON w.medicine_id = m.id AND w.event = 'WITHDRAWN'""";

	private final JdbcClient jdbc;

	JdbcMedicineRepository(@Qualifier("pharmacyJdbc") JdbcClient jdbc) {
		this.jdbc = jdbc;
	}

	@Override
	public boolean insert(Medicine m) {
		return jdbc.sql("""
				INSERT INTO pharmacy.medicines (id, ingredient, brand, strength, dosage_form, pack_size, pack_unit,
				    prescription_required, controlled, restricted, created_by, created_at)
				VALUES (:id, :ingredient, :brand, :strength, :form, :packSize, :packUnit, :rx, :controlled, :restricted,
				    :by, :at)
				ON CONFLICT DO NOTHING""")
				.param("id", m.id()).param("ingredient", m.ingredient()).param("brand", m.brand())
				.param("strength", m.strength()).param("form", m.dosageForm().name()).param("packSize", m.packSize())
				.param("packUnit", m.packUnit()).param("rx", m.prescriptionRequired()).param("controlled", m.controlled())
				.param("restricted", m.restricted()).param("by", m.createdBy()).param("at", Timestamp.from(m.createdAt()))
				.update() == 1;
	}

	@Override
	public Optional<Medicine> find(UUID id) {
		return jdbc.sql(MEDICINE + " WHERE m.id = :id").param("id", id).query((rs, n) -> medicine(rs)).optional();
	}

	@Override
	public List<Medicine> list(MedicineStatus status, int limit) {
		String where = status == null ? "" : switch (status) {
			case DRAFT -> " WHERE a.medicine_id IS NULL AND w.medicine_id IS NULL";
			case ACTIVE -> " WHERE a.medicine_id IS NOT NULL AND w.medicine_id IS NULL";
			case WITHDRAWN -> " WHERE w.medicine_id IS NOT NULL";
		};
		return jdbc.sql(MEDICINE + where + " ORDER BY m.created_at DESC, m.id LIMIT :limit").param("limit", limit)
				.query((rs, n) -> medicine(rs)).list();
	}

	@Override
	public List<Medicine> search(String likeText, int limit) {
		return jdbc.sql(MEDICINE + "\n" + """
				 WHERE a.medicine_id IS NOT NULL AND w.medicine_id IS NULL AND NOT m.controlled AND NOT m.restricted
				   AND (lower(m.ingredient) LIKE :q ESCAPE '\\' OR lower(coalesce(m.brand, '')) LIKE :q ESCAPE '\\')
				 ORDER BY lower(m.ingredient), lower(coalesce(m.brand, '')), m.strength, m.id LIMIT :limit""")
				.param("q", "%" + likeText + "%").param("limit", limit).query((rs, n) -> medicine(rs)).list();
	}

	@Override
	public boolean recordEvent(UUID medicineId, String event, UUID by, Instant at) {
		return jdbc.sql("""
				INSERT INTO pharmacy.medicine_events (medicine_id, event, recorded_by, recorded_at)
				VALUES (:m, :event, :by, :at) ON CONFLICT DO NOTHING""")
				.param("m", medicineId).param("event", event).param("by", by).param("at", Timestamp.from(at)).update() == 1;
	}

	@Override
	public boolean insertRecall(UUID medicineId, String batchNumber, UUID by, Instant at) {
		return jdbc.sql("""
				INSERT INTO pharmacy.medicine_recalls (medicine_id, batch_number, recalled_by, recalled_at)
				VALUES (:m, :batch, :by, :at) ON CONFLICT DO NOTHING""")
				.param("m", medicineId).param("batch", batchNumber).param("by", by).param("at", Timestamp.from(at))
				.update() == 1;
	}

	@Override
	public boolean isRecalled(UUID medicineId, String batchNumber) {
		return jdbc.sql("""
				SELECT EXISTS (SELECT 1 FROM pharmacy.medicine_recalls WHERE medicine_id = :m AND batch_key = :key)""")
				.param("m", medicineId).param("key", key(batchNumber)).query(Boolean.class).single();
	}

	@Override
	public boolean anyRecalled(Collection<String> batchNumbers) {
		if (batchNumbers.isEmpty()) {
			return false;
		}
		return jdbc.sql("SELECT EXISTS (SELECT 1 FROM pharmacy.medicine_recalls WHERE batch_key IN (:keys))")
				.param("keys", batchNumbers.stream().map(JdbcMedicineRepository::key).toList()).query(Boolean.class).single();
	}

	@Override
	public void saveStock(StockLine s) {
		jdbc.sql("""
				INSERT INTO pharmacy.stock (facility_id, medicine_id, batch_number, expiry_date, quantity, unit_price_tzs,
				    verified_by, verified_at)
				VALUES (:f, :m, :batch, :expiry, :quantity, :price, :by, :at)
				ON CONFLICT (facility_id, medicine_id, batch_number) DO UPDATE SET expiry_date = excluded.expiry_date,
				    quantity = excluded.quantity, unit_price_tzs = excluded.unit_price_tzs,
				    verified_by = excluded.verified_by, verified_at = excluded.verified_at""")
				.param("f", s.facilityId()).param("m", s.medicineId()).param("batch", s.batchNumber())
				.param("expiry", Date.valueOf(s.expiryDate())).param("quantity", s.quantity()).param("price", s.unitPriceTzs())
				.param("by", s.verifiedBy()).param("at", Timestamp.from(s.verifiedAt())).update();
		jdbc.sql("""
				INSERT INTO pharmacy.stock_changes (facility_id, medicine_id, batch_number, expiry_date, quantity,
				    unit_price_tzs, changed_by, changed_at)
				VALUES (:f, :m, :batch, :expiry, :quantity, :price, :by, :at)""")
				.param("f", s.facilityId()).param("m", s.medicineId()).param("batch", s.batchNumber())
				.param("expiry", Date.valueOf(s.expiryDate())).param("quantity", s.quantity()).param("price", s.unitPriceTzs())
				.param("by", s.verifiedBy()).param("at", Timestamp.from(s.verifiedAt())).update();
	}

	@Override
	public List<StockRow> stockOf(UUID facilityId, int limit) {
		return jdbc.sql("""
				SELECT s.facility_id, s.medicine_id, s.batch_number, s.expiry_date, s.quantity, s.unit_price_tzs,
				       s.verified_by, s.verified_at,
				       EXISTS (SELECT 1 FROM pharmacy.medicine_recalls r
				                WHERE r.medicine_id = s.medicine_id AND r.batch_key = s.batch_key) AS recalled,
				       m.*
				FROM pharmacy.stock s
				JOIN (""" + MEDICINE + """
				) m ON m.id = s.medicine_id
				WHERE s.facility_id = :f
				ORDER BY lower(m.ingredient), s.expiry_date, s.batch_number LIMIT :limit""")
				.param("f", facilityId).param("limit", limit)
				.query((rs, n) -> new StockRow(stockLine(rs), medicine(rs), rs.getBoolean("recalled"))).list();
	}

	@Override
	public List<Offer> offers(UUID medicineId, Collection<UUID> facilityIds, LocalDate today, Instant confirmedAfter) {
		if (facilityIds.isEmpty()) {
			return List.of();
		}
		return jdbc.sql("""
				SELECT s.facility_id, min(s.unit_price_tzs) AS price, max(s.verified_at) AS confirmed
				FROM pharmacy.stock s
				WHERE s.medicine_id = :m AND s.facility_id IN (:ids) AND s.expiry_date >= :today
				  AND s.quantity > coalesce((
				        SELECT sum(h.quantity) FROM pharmacy.reservations h
				         WHERE h.facility_id = s.facility_id AND h.medicine_id = s.medicine_id
				           AND h.batch_number = s.batch_number AND h.expires_at > now()
				           AND NOT EXISTS (SELECT 1 FROM pharmacy.order_events e
				                            WHERE e.order_id = h.order_id AND e.event IN ('COMPLETED', 'CANCELLED'))), 0)
				  AND s.verified_at > :after
				  AND NOT EXISTS (SELECT 1 FROM pharmacy.medicine_recalls r
				                   WHERE r.medicine_id = s.medicine_id AND r.batch_key = s.batch_key)
				GROUP BY s.facility_id""")
				.param("m", medicineId).param("ids", facilityIds).param("today", Date.valueOf(today))
				.param("after", Timestamp.from(confirmedAfter))
				.query((rs, n) -> new Offer(rs.getObject("facility_id", UUID.class), rs.getInt("price"),
						rs.getTimestamp("confirmed").toInstant()))
				.list();
	}

	/** The same reduction as the generated {@code batch_key} columns. */
	private static String key(String batchNumber) {
		return batchNumber.toUpperCase(Locale.ROOT).replaceAll("[^A-Z0-9]", "");
	}

	private static Medicine medicine(ResultSet rs) throws SQLException {
		return new Medicine(rs.getObject("id", UUID.class), rs.getString("ingredient"), rs.getString("brand"),
				rs.getString("strength"), DosageForm.valueOf(rs.getString("dosage_form")), rs.getInt("pack_size"),
				rs.getString("pack_unit"), rs.getBoolean("prescription_required"), rs.getBoolean("controlled"),
				rs.getBoolean("restricted"), rs.getObject("created_by", UUID.class),
				rs.getTimestamp("created_at").toInstant(), MedicineStatus.valueOf(rs.getString("status")));
	}

	private static StockLine stockLine(ResultSet rs) throws SQLException {
		return new StockLine(rs.getObject("facility_id", UUID.class), rs.getObject("medicine_id", UUID.class),
				rs.getString("batch_number"), rs.getDate("expiry_date").toLocalDate(), rs.getInt("quantity"),
				rs.getInt("unit_price_tzs"), rs.getObject("verified_by", UUID.class),
				rs.getTimestamp("verified_at").toInstant());
	}
}
