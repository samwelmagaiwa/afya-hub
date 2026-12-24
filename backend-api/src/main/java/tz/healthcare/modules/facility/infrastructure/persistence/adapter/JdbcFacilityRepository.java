package tz.healthcare.modules.facility.infrastructure.persistence.adapter;

import java.sql.Date;
import java.sql.ResultSet;
import java.sql.SQLException;
import java.sql.Timestamp;
import java.time.Instant;
import java.time.LocalTime;
import java.util.List;
import java.util.Optional;
import java.util.UUID;

import org.springframework.beans.factory.annotation.Qualifier;
import org.springframework.dao.DuplicateKeyException;
import org.springframework.jdbc.core.simple.JdbcClient;
import org.springframework.stereotype.Repository;

import tz.healthcare.modules.facility.domain.enums.AffiliationStatus;
import tz.healthcare.modules.facility.domain.enums.FacilityStatus;
import tz.healthcare.modules.facility.domain.enums.FacilityType;
import tz.healthcare.modules.facility.domain.enums.LicenceStatus;
import tz.healthcare.modules.facility.domain.enums.MemberRole;
import tz.healthcare.modules.facility.domain.enums.WorkArrangement;
import tz.healthcare.modules.facility.domain.model.Affiliation;
import tz.healthcare.modules.facility.domain.model.Branch;
import tz.healthcare.modules.facility.domain.model.ChangeEvent;
import tz.healthcare.modules.facility.domain.model.Facility;
import tz.healthcare.modules.facility.domain.model.FacilityLicence;
import tz.healthcare.modules.facility.domain.model.GeoPoint;
import tz.healthcare.modules.facility.domain.model.OperatingHours;
import tz.healthcare.modules.facility.domain.repository.FacilityRepository;
import tz.healthcare.shared.error.DomainExceptions.Conflict;
import tz.healthcare.shared.model.Jurisdiction;

/** Facility registry on the facilities module's own database role. All values are bound parameters. */
@Repository
class JdbcFacilityRepository implements FacilityRepository {

	private static final String FACILITY_COLUMNS = """
			id, legal_name, trading_name, facility_type, jurisdiction, hfr_identifier, address_text,
			ST_Y(CAST(location AS geometry)) AS lat, ST_X(CAST(location AS geometry)) AS lon, status, created_by,
			submitted_at, decided_at, decision_reason, source_reference""";

	private final JdbcClient jdbc;

	JdbcFacilityRepository(@Qualifier("facilitiesJdbc") JdbcClient jdbc) {
		this.jdbc = jdbc;
	}

	@Override
	public Optional<tz.healthcare.shared.idempotency.IdempotencyKey.Stored> findIdempotent(UUID userId, String key) {
		jdbc.sql("DELETE FROM facilities.idempotency_keys WHERE user_id = :u AND idem_key = :k AND created_at < :cutoff")
				.param("u", userId).param("k", key)
				.param("cutoff", Timestamp.from(Instant.now().minus(tz.healthcare.shared.idempotency.IdempotencyKey.RETENTION)))
				.update();
		return jdbc.sql("SELECT request_hash, resource_id FROM facilities.idempotency_keys WHERE user_id = :u AND idem_key = :k")
				.param("u", userId).param("k", key)
				.query((rs, n) -> new tz.healthcare.shared.idempotency.IdempotencyKey.Stored(rs.getString("request_hash"),
						rs.getObject("resource_id", UUID.class)))
				.optional();
	}

	@Override
	public void storeIdempotent(UUID userId, String key, String requestHash, UUID resourceId, Instant at) {
		try {
			jdbc.sql("INSERT INTO facilities.idempotency_keys (user_id, idem_key, request_hash, resource_id, created_at) "
					+ "VALUES (:u, :k, :h, :r, :at)").param("u", userId).param("k", key).param("h", requestHash)
					.param("r", resourceId).param("at", Timestamp.from(at)).update();
		}
		catch (DuplicateKeyException ex) {
			throw new Conflict("The same request is already being processed. Retry shortly.");
		}
	}

	@Override
	public void insertFacility(Facility f) {
		try {
			jdbc.sql("""
					INSERT INTO facilities.healthcare_facilities (id, legal_name, trading_name, facility_type, jurisdiction,
					    hfr_identifier, address_text, location, status, created_by, submitted_at)
					VALUES (:id, :legal, :trading, :type, :jur, :hfr, :addr,
					        CAST(ST_SetSRID(ST_MakePoint(:lon, :lat), 4326) AS geography), :status, :by, :at)""")
					.param("id", f.id()).param("legal", f.legalName()).param("trading", f.tradingName())
					.param("type", f.type().name()).param("jur", f.jurisdiction().code())
					.param("hfr", f.hfrIdentifier()).param("addr", f.addressText())
					.param("lon", f.location().longitude()).param("lat", f.location().latitude())
					.param("status", f.status().name()).param("by", f.createdBy())
					.param("at", Timestamp.from(f.submittedAt())).update();
		}
		catch (DuplicateKeyException ex) {
			throw new Conflict("A facility with this identifier already exists.");
		}
	}

	@Override
	public void insertLicence(UUID facilityId, FacilityLicence l) {
		try {
			jdbc.sql("""
					INSERT INTO facilities.facility_licences (id, facility_id, authority, licence_type, licence_number,
					    valid_to, status)
					VALUES (:id, :f, :a, :t, :n, :v, :s)""").param("id", l.id()).param("f", facilityId)
					.param("a", l.authority()).param("t", l.licenceType()).param("n", l.licenceNumber())
					.param("v", Date.valueOf(l.validTo())).param("s", l.status().name()).update();
		}
		catch (DuplicateKeyException ex) {
			throw new Conflict("This licence is already recorded for the facility.");
		}
	}

	@Override
	public Optional<FacilityLicence> findLicence(UUID facilityId, UUID licenceId) {
		return jdbc.sql(LICENCE_SELECT + " WHERE facility_id = :f AND id = :id").param("f", facilityId)
				.param("id", licenceId).query(JdbcFacilityRepository::licence).optional();
	}

	@Override
	public long countLicences(UUID facilityId) {
		return jdbc.sql("SELECT count(*) FROM facilities.facility_licences WHERE facility_id = :f")
				.param("f", facilityId).query(Long.class).single();
	}

	@Override
	public boolean decideLicence(UUID facilityId, UUID licenceId, LicenceStatus from, LicenceStatus to,
			UUID decidedBy, Instant at, String reason, String sourceReference) {
		return jdbc.sql("""
				UPDATE facilities.facility_licences
				   SET status = :to, decided_by = :by, decided_at = :at, decision_reason = :reason,
				       source_reference = :src
				 WHERE id = :id AND facility_id = :f AND status = :from""").param("to", to.name())
				.param("by", decidedBy).param("at", Timestamp.from(at)).param("reason", reason)
				.param("src", sourceReference).param("id", licenceId).param("f", facilityId)
				.param("from", from.name()).update() == 1;
	}

	@Override
	public void decideLicencesOf(UUID facilityId, LicenceStatus from, LicenceStatus to, UUID decidedBy, Instant at,
			String sourceReference) {
		jdbc.sql("""
				UPDATE facilities.facility_licences
				   SET status = :to, decided_by = :by, decided_at = :at, source_reference = :src
				 WHERE facility_id = :f AND status = :from""").param("to", to.name()).param("by", decidedBy)
				.param("at", Timestamp.from(at)).param("src", sourceReference).param("f", facilityId)
				.param("from", from.name()).update();
	}

	@Override
	public void insertMember(UUID facilityId, UUID userId, MemberRole role) {
		jdbc.sql("INSERT INTO facilities.facility_members (facility_id, user_id, member_role) VALUES (:f, :u, :r)")
				.param("f", facilityId).param("u", userId).param("r", role.name()).update();
	}

	@Override
	public Optional<Facility> findFacility(UUID id) {
		return jdbc.sql("SELECT " + FACILITY_COLUMNS + " FROM facilities.healthcare_facilities WHERE id = :id")
				.param("id", id).query(JdbcFacilityRepository::facility).optional();
	}

	@Override
	public List<FacilityLicence> findLicences(UUID facilityId) {
		return jdbc.sql(LICENCE_SELECT + " WHERE facility_id = :f ORDER BY created_at, id").param("f", facilityId)
				.query(JdbcFacilityRepository::licence).list();
	}

	@Override
	public Optional<MemberRole> findActiveMemberRole(UUID facilityId, UUID userId) {
		return jdbc.sql("""
				SELECT member_role FROM facilities.facility_members
				WHERE facility_id = :f AND user_id = :u AND status = 'ACTIVE'""").param("f", facilityId)
				.param("u", userId).query(String.class).optional().map(MemberRole::valueOf);
	}

	@Override
	public List<Facility> findByMember(UUID userId) {
		return jdbc.sql("SELECT " + FACILITY_COLUMNS + """
				 FROM facilities.healthcare_facilities
				WHERE id IN (SELECT facility_id FROM facilities.facility_members WHERE user_id = :u AND status = 'ACTIVE')
				ORDER BY submitted_at""").param("u", userId).query(JdbcFacilityRepository::facility).list();
	}

	@Override
	public long countSubmittedBy(UUID userId) {
		return jdbc.sql("SELECT count(*) FROM facilities.healthcare_facilities WHERE created_by = :u AND status = 'SUBMITTED'")
				.param("u", userId).query(Long.class).single();
	}

	@Override
	public List<Facility> findByStatus(FacilityStatus status, int limit, int offset) {
		return jdbc.sql("SELECT " + FACILITY_COLUMNS + """
				 FROM facilities.healthcare_facilities WHERE status = :s
				ORDER BY submitted_at, id LIMIT :limit OFFSET :offset""").param("s", status.name())
				.param("limit", limit).param("offset", offset).query(JdbcFacilityRepository::facility).list();
	}

	@Override
	public boolean transition(UUID id, FacilityStatus from, FacilityStatus to, UUID decidedBy, Instant at,
			String reason, String sourceReference) {
		return jdbc.sql("""
				UPDATE facilities.healthcare_facilities
				   SET status = :to, decided_by = :by, decided_at = :at, decision_reason = :reason,
				       source_reference = COALESCE(:src, source_reference), version = version + 1
				 WHERE id = :id AND status = :from""").param("to", to.name()).param("by", decidedBy)
				.param("at", Timestamp.from(at)).param("reason", reason).param("src", sourceReference)
				.param("id", id).param("from", from.name()).update() == 1;
	}

	@Override
	public void insertAffiliation(Affiliation a) {
		try {
			jdbc.sql("""
					INSERT INTO facilities.facility_affiliations (id, facility_id, professional_id, user_id,
					    role_at_facility, department, status, requested_at, start_date, work_arrangement, is_current,
					    end_date)
					VALUES (:id, :f, :p, :u, :role, :dept, :status, :at, :start, :arr, :cur, :end)""").param("id", a.id())
					.param("f", a.facilityId()).param("p", a.professionalId()).param("u", a.userId())
					.param("role", a.roleAtFacility()).param("dept", a.department()).param("status", a.status().name())
					.param("at", Timestamp.from(a.requestedAt())).param("start", Date.valueOf(a.startDate()))
					.param("arr", a.workArrangement().name()).param("cur", a.current())
					.param("end", a.endDate() == null ? null : Date.valueOf(a.endDate())).update();
		}
		catch (DuplicateKeyException ex) {
			throw new Conflict("There is already an open or approved affiliation at this facility.");
		}
	}

	@Override
	public Optional<Affiliation> findAffiliation(UUID facilityId, UUID affiliationId) {
		return jdbc.sql(AFFILIATION_SELECT + " WHERE facility_id = :f AND id = :id").param("f", facilityId)
				.param("id", affiliationId).query(JdbcFacilityRepository::affiliation).optional();
	}

	@Override
	public List<Affiliation> findAffiliations(UUID facilityId, AffiliationStatus status) {
		return jdbc.sql(AFFILIATION_SELECT + " WHERE facility_id = :f AND status = :s ORDER BY requested_at LIMIT 100")
				.param("f", facilityId).param("s", status.name()).query(JdbcFacilityRepository::affiliation).list();
	}

	@Override
	public boolean decideAffiliation(UUID id, AffiliationStatus from, AffiliationStatus to, UUID decidedBy, Instant at) {
		return jdbc.sql("""
				UPDATE facilities.facility_affiliations
				   SET status = :to, decided_by = :by, decided_at = :at, version = version + 1
				 WHERE id = :id AND status = :from""").param("to", to.name()).param("by", decidedBy)
				.param("at", Timestamp.from(at)).param("id", id).param("from", from.name()).update() == 1;
	}

	@Override
	public List<Facility> searchVerified(String escapedText, String type, Jurisdiction jurisdiction, int limit) {
		String pattern = "%" + escapedText.toLowerCase(java.util.Locale.ROOT) + "%";
		return jdbc.sql("SELECT " + FACILITY_COLUMNS + """
				 FROM facilities.healthcare_facilities
				WHERE status = 'VERIFIED'
				  AND (lower(legal_name) LIKE :p ESCAPE '\\' OR lower(coalesce(trading_name, '')) LIKE :p ESCAPE '\\')
				  AND (CAST(:type AS varchar) IS NULL OR facility_type = :type)
				  AND (CAST(:jur AS varchar) IS NULL OR jurisdiction = :jur)
				ORDER BY legal_name, id LIMIT :limit""").param("p", pattern).param("type", type)
				.param("jur", jurisdiction == null ? null : jurisdiction.code()).param("limit", limit)
				.query(JdbcFacilityRepository::facility).list();
	}

	@Override
	public java.util.Map<tz.healthcare.shared.model.ServiceFamily, java.util.Set<tz.healthcare.shared.model.ServiceMode>> findServices(
			UUID facilityId) {
		return findServicesOf(List.of(facilityId)).getOrDefault(facilityId, java.util.Map.of());
	}

	@Override
	public java.util.Map<UUID, java.util.Map<tz.healthcare.shared.model.ServiceFamily, java.util.Set<tz.healthcare.shared.model.ServiceMode>>> findServicesOf(
			java.util.Collection<UUID> facilityIds) {
		java.util.Map<UUID, java.util.Map<tz.healthcare.shared.model.ServiceFamily, java.util.Set<tz.healthcare.shared.model.ServiceMode>>> out = new java.util.HashMap<>();
		if (facilityIds.isEmpty()) {
			return out;
		}
		jdbc.sql("""
				SELECT facility_id, family, mode FROM facilities.facility_services
				 WHERE facility_id IN (:ids) ORDER BY family, mode""").param("ids", facilityIds).query((rs, n) -> {
			out.computeIfAbsent(rs.getObject("facility_id", UUID.class), k -> new java.util.EnumMap<>(
					tz.healthcare.shared.model.ServiceFamily.class))
					.computeIfAbsent(tz.healthcare.shared.model.ServiceFamily.valueOf(rs.getString("family")),
							k -> java.util.EnumSet.noneOf(tz.healthcare.shared.model.ServiceMode.class))
					.add(tz.healthcare.shared.model.ServiceMode.valueOf(rs.getString("mode")));
			return null;
		}).list();
		return out;
	}

	@Override
	public void replaceServices(UUID facilityId,
			java.util.Map<tz.healthcare.shared.model.ServiceFamily, java.util.Set<tz.healthcare.shared.model.ServiceMode>> services) {
		jdbc.sql("DELETE FROM facilities.facility_services WHERE facility_id = :f").param("f", facilityId).update();
		services.forEach((family, modes) -> modes.forEach(mode -> jdbc.sql("""
				INSERT INTO facilities.facility_services (facility_id, family, mode) VALUES (:f, :fam, :mode)""")
				.param("f", facilityId).param("fam", family.name()).param("mode", mode.name()).update()));
	}

	@Override
	public List<tz.healthcare.shared.ports.FacilityDirectory.FacilityHit> findVerifiedNear(double latitude,
			double longitude, int radiusMeters, tz.healthcare.shared.ports.FacilityDirectory.Filter filter,
			int weekday, java.time.LocalTime now, int limit) {
		// All values are bound parameters. Open-now is null when no hours are published, so "unknown" is never
		// shown as open. The point is used here and nowhere else.
		return jdbc.sql("""
				SELECT * FROM (
				  SELECT f.id, coalesce(f.trading_name, f.legal_name) AS name, f.facility_type, f.jurisdiction,
				         f.address_text, ST_Y(CAST(f.location AS geometry)) AS lat, ST_X(CAST(f.location AS geometry)) AS lon,
				         ST_Distance(f.location, CAST(ST_SetSRID(ST_MakePoint(:lon, :lat), 4326) AS geography)) AS dist,
				         CASE WHEN NOT EXISTS (SELECT 1 FROM facilities.facility_operating_hours h WHERE h.facility_id = f.id)
				              THEN NULL
				              ELSE EXISTS (SELECT 1 FROM facilities.facility_operating_hours h
				                            WHERE h.facility_id = f.id AND h.weekday = :wd
				                              AND CAST(:now AS time) >= h.opens AND CAST(:now AS time) < h.closes) END AS open_now
				    FROM facilities.healthcare_facilities f
				   WHERE f.status = 'VERIFIED'
				     AND ST_DWithin(f.location, CAST(ST_SetSRID(ST_MakePoint(:lon, :lat), 4326) AS geography), :radius)
				     AND (CAST(:type AS varchar) IS NULL OR f.facility_type = :type)
				     AND (CAST(:like AS varchar) IS NULL OR lower(f.legal_name) LIKE :like ESCAPE '\\'
				          OR lower(coalesce(f.trading_name, '')) LIKE :like ESCAPE '\\')
				     AND (CAST(:family AS varchar) IS NULL OR EXISTS (
				            SELECT 1 FROM facilities.facility_services s
				             WHERE s.facility_id = f.id AND s.family = :family
				               AND (CAST(:mode AS varchar) IS NULL OR s.mode = :mode)))
				) r
				WHERE (NOT :openOnly OR r.open_now IS TRUE)
				ORDER BY (r.open_now IS TRUE) DESC, r.dist, r.id
				LIMIT :limit""").param("lat", latitude).param("lon", longitude).param("radius", radiusMeters)
				.param("wd", weekday).param("now", java.sql.Time.valueOf(now)).param("type", filter.type())
				.param("like", filter.likeText() == null ? null : "%" + filter.likeText() + "%")
				.param("family", filter.service() == null ? null : filter.service().name())
				.param("mode", filter.mode() == null ? null : filter.mode().name())
				.param("openOnly", filter.openNowOnly()).param("limit", limit)
				.query((rs, n) -> new tz.healthcare.shared.ports.FacilityDirectory.FacilityHit(
						rs.getObject("id", UUID.class), rs.getString("name"), rs.getString("facility_type"),
						rs.getString("jurisdiction"), rs.getString("address_text"), rs.getDouble("lat"),
						rs.getDouble("lon"), rs.getDouble("dist"), (Boolean) rs.getObject("open_now"),
						java.util.Map.of()))
				.list();
	}

	@Override
	public boolean isApprovedAffiliate(UUID facilityId, UUID professionalId) {
		return jdbc.sql("""
				SELECT EXISTS (SELECT 1 FROM facilities.facility_affiliations
				 WHERE facility_id = :facility AND professional_id = :professional
				   AND status = 'APPROVED' AND is_current AND start_date <= CURRENT_DATE)""")
				.param("facility", facilityId).param("professional", professionalId).query(Boolean.class).single();
	}

	@Override
	public List<UUID> findApprovedFacilityIds(UUID professionalId) {
		return jdbc.sql("""
				SELECT DISTINCT facility_id FROM facilities.facility_affiliations
				 WHERE professional_id = :professional AND status = 'APPROVED' AND is_current AND start_date <= CURRENT_DATE
				 ORDER BY facility_id LIMIT 50""")
				.param("professional", professionalId)
				.query((rs, n) -> rs.getObject("facility_id", UUID.class)).list();
	}

	@Override
	public List<tz.healthcare.shared.ports.FacilityDirectory.Affiliate> findApprovedAffiliates(
			java.util.Collection<UUID> facilityIds) {
		if (facilityIds.isEmpty()) {
			return List.of();
		}
		return jdbc.sql("""
				SELECT facility_id, professional_id, role_at_facility FROM facilities.facility_affiliations
				 WHERE facility_id IN (:ids) AND status = 'APPROVED' AND is_current AND start_date <= CURRENT_DATE
				 ORDER BY facility_id, professional_id""").param("ids", facilityIds)
				.query((rs, n) -> new tz.healthcare.shared.ports.FacilityDirectory.Affiliate(
						rs.getObject("facility_id", UUID.class), rs.getObject("professional_id", UUID.class),
						rs.getString("role_at_facility")))
				.list();
	}

	@Override
	public void updateProfile(UUID facilityId, String tradingName, String addressText, GeoPoint location) {
		jdbc.sql("""
				UPDATE facilities.healthcare_facilities
				   SET trading_name = :trading, address_text = :addr,
				       location = CAST(ST_SetSRID(ST_MakePoint(:lon, :lat), 4326) AS geography), version = version + 1
				 WHERE id = :id""").param("trading", tradingName).param("addr", addressText)
				.param("lon", location.longitude()).param("lat", location.latitude()).param("id", facilityId).update();
	}

	@Override
	public List<OperatingHours> findHours(UUID facilityId) {
		return jdbc.sql("""
				SELECT weekday, opens, closes FROM facilities.facility_operating_hours
				WHERE facility_id = :f ORDER BY weekday""").param("f", facilityId)
				.query((rs, n) -> new OperatingHours(rs.getInt("weekday"), rs.getObject("opens", LocalTime.class),
						rs.getObject("closes", LocalTime.class)))
				.list();
	}

	@Override
	public void replaceHours(UUID facilityId, List<OperatingHours> hours) {
		jdbc.sql("DELETE FROM facilities.facility_operating_hours WHERE facility_id = :f").param("f", facilityId)
				.update();
		for (OperatingHours h : hours) {
			jdbc.sql("""
					INSERT INTO facilities.facility_operating_hours (facility_id, weekday, opens, closes)
					VALUES (:f, :d, :o, :c)""").param("f", facilityId).param("d", h.weekday()).param("o", h.opens())
					.param("c", h.closes()).update();
		}
	}

	@Override
	public void insertChange(UUID facilityId, ChangeEvent e) {
		jdbc.sql("""
				INSERT INTO facilities.facility_change_events (id, facility_id, changed_by, changed_at, field,
				    old_value, new_value)
				VALUES (:id, :f, :by, :at, :field, :old, :new)""").param("id", UUID.randomUUID())
				.param("f", facilityId).param("by", e.changedBy()).param("at", Timestamp.from(e.changedAt()))
				.param("field", e.field()).param("old", e.oldValue()).param("new", e.newValue()).update();
	}

	@Override
	public List<ChangeEvent> findChanges(UUID facilityId, int limit) {
		return jdbc.sql("""
				SELECT changed_by, changed_at, field, old_value, new_value FROM facilities.facility_change_events
				WHERE facility_id = :f ORDER BY changed_at DESC, id LIMIT :limit""").param("f", facilityId)
				.param("limit", limit)
				.query((rs, n) -> new ChangeEvent(rs.getObject("changed_by", UUID.class),
						rs.getTimestamp("changed_at").toInstant(), rs.getString("field"), rs.getString("old_value"),
						rs.getString("new_value")))
				.list();
	}

	@Override
	public void insertBranch(Branch b) {
		try {
			jdbc.sql("""
					INSERT INTO facilities.facility_branches (id, facility_id, name, address_text, location, status)
					VALUES (:id, :f, :name, :addr, CAST(ST_SetSRID(ST_MakePoint(:lon, :lat), 4326) AS geography), :s)""")
					.param("id", b.id()).param("f", b.facilityId()).param("name", b.name())
					.param("addr", b.addressText()).param("lon", b.location().longitude())
					.param("lat", b.location().latitude()).param("s", b.status()).update();
		}
		catch (DuplicateKeyException ex) {
			throw new Conflict("The facility already has a branch with this name.");
		}
	}

	@Override
	public long countBranches(UUID facilityId) {
		return jdbc.sql("SELECT count(*) FROM facilities.facility_branches WHERE facility_id = :f")
				.param("f", facilityId).query(Long.class).single();
	}

	@Override
	public List<Branch> findBranches(UUID facilityId) {
		return jdbc.sql(BRANCH_SELECT + " WHERE facility_id = :f ORDER BY name").param("f", facilityId)
				.query(JdbcFacilityRepository::branch).list();
	}

	@Override
	public Optional<Branch> findBranch(UUID facilityId, UUID branchId) {
		return jdbc.sql(BRANCH_SELECT + " WHERE facility_id = :f AND id = :id").param("f", facilityId)
				.param("id", branchId).query(JdbcFacilityRepository::branch).optional();
	}

	@Override
	public boolean closeBranch(UUID facilityId, UUID branchId, Instant at) {
		return jdbc.sql("""
				UPDATE facilities.facility_branches SET status = 'CLOSED', closed_at = :at
				 WHERE id = :id AND facility_id = :f AND status = 'ACTIVE'""").param("at", Timestamp.from(at))
				.param("id", branchId).param("f", facilityId).update() == 1;
	}

	private static final String BRANCH_SELECT = """
			SELECT id, facility_id, name, address_text, ST_Y(CAST(location AS geometry)) AS lat,
			       ST_X(CAST(location AS geometry)) AS lon, status FROM facilities.facility_branches""";

	private static final String AFFILIATION_SELECT = """
			SELECT id, facility_id, professional_id, user_id, role_at_facility, department, status, requested_at,
			       start_date, work_arrangement, is_current, end_date
			  FROM facilities.facility_affiliations""";

	private static final String LICENCE_SELECT = """
			SELECT id, authority, licence_type, licence_number, valid_to, status FROM facilities.facility_licences""";

	private static Facility facility(ResultSet rs, int n) throws SQLException {
		Timestamp decided = rs.getTimestamp("decided_at");
		return new Facility(rs.getObject("id", UUID.class), rs.getString("legal_name"), rs.getString("trading_name"),
				FacilityType.valueOf(rs.getString("facility_type")), Jurisdiction.fromCode(rs.getString("jurisdiction")),
				rs.getString("hfr_identifier"), rs.getString("address_text"),
				new GeoPoint(rs.getDouble("lat"), rs.getDouble("lon")), FacilityStatus.valueOf(rs.getString("status")),
				rs.getObject("created_by", UUID.class), rs.getTimestamp("submitted_at").toInstant(),
				decided == null ? null : decided.toInstant(), rs.getString("decision_reason"),
				rs.getString("source_reference"));
	}

	private static Affiliation affiliation(ResultSet rs, int n) throws SQLException {
		return new Affiliation(rs.getObject("id", UUID.class), rs.getObject("facility_id", UUID.class),
				rs.getObject("professional_id", UUID.class), rs.getObject("user_id", UUID.class),
				rs.getString("role_at_facility"), rs.getString("department"),
				AffiliationStatus.valueOf(rs.getString("status")), rs.getTimestamp("requested_at").toInstant(),
				rs.getDate("start_date").toLocalDate(), WorkArrangement.valueOf(rs.getString("work_arrangement")),
				rs.getBoolean("is_current"), rs.getDate("end_date") == null ? null : rs.getDate("end_date").toLocalDate());
	}

	private static FacilityLicence licence(ResultSet rs, int n) throws SQLException {
		return new FacilityLicence(rs.getObject("id", UUID.class), rs.getString("authority"),
				rs.getString("licence_type"), rs.getString("licence_number"), rs.getDate("valid_to").toLocalDate(),
				LicenceStatus.valueOf(rs.getString("status")));
	}

	private static Branch branch(ResultSet rs, int n) throws SQLException {
		return new Branch(rs.getObject("id", UUID.class), rs.getObject("facility_id", UUID.class),
				rs.getString("name"), rs.getString("address_text"),
				new GeoPoint(rs.getDouble("lat"), rs.getDouble("lon")), rs.getString("status"));
	}
}
