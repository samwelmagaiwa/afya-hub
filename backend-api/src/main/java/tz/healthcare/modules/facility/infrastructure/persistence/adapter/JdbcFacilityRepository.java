package tz.healthcare.modules.facility.infrastructure.persistence.adapter;

import java.sql.Date;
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

import tz.healthcare.modules.facility.domain.enums.AffiliationStatus;
import tz.healthcare.modules.facility.domain.enums.FacilityStatus;
import tz.healthcare.modules.facility.domain.enums.FacilityType;
import tz.healthcare.modules.facility.domain.enums.MemberRole;
import tz.healthcare.modules.facility.domain.model.Affiliation;
import tz.healthcare.modules.facility.domain.model.Facility;
import tz.healthcare.modules.facility.domain.model.FacilityLicence;
import tz.healthcare.modules.facility.domain.model.GeoPoint;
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
		jdbc.sql("""
				INSERT INTO facilities.facility_licences (id, facility_id, authority, licence_type, licence_number, valid_to)
				VALUES (:id, :f, :a, :t, :n, :v)""").param("id", UUID.randomUUID()).param("f", facilityId)
				.param("a", l.authority()).param("t", l.licenceType()).param("n", l.licenceNumber())
				.param("v", Date.valueOf(l.validTo())).update();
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
		return jdbc.sql("""
				SELECT authority, licence_type, licence_number, valid_to FROM facilities.facility_licences
				WHERE facility_id = :f ORDER BY created_at""").param("f", facilityId)
				.query((rs, n) -> new FacilityLicence(rs.getString("authority"), rs.getString("licence_type"),
						rs.getString("licence_number"), rs.getDate("valid_to").toLocalDate()))
				.list();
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
					    role_at_facility, department, status, requested_at)
					VALUES (:id, :f, :p, :u, :role, :dept, :status, :at)""").param("id", a.id())
					.param("f", a.facilityId()).param("p", a.professionalId()).param("u", a.userId())
					.param("role", a.roleAtFacility()).param("dept", a.department()).param("status", a.status().name())
					.param("at", Timestamp.from(a.requestedAt())).update();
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

	private static final String AFFILIATION_SELECT = """
			SELECT id, facility_id, professional_id, user_id, role_at_facility, department, status, requested_at
			  FROM facilities.facility_affiliations""";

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
				AffiliationStatus.valueOf(rs.getString("status")), rs.getTimestamp("requested_at").toInstant());
	}
}
