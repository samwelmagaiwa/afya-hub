package tz.healthcare.modules.professional.infrastructure.persistence.adapter;

import java.sql.Date;
import java.sql.ResultSet;
import java.sql.SQLException;
import java.sql.Timestamp;
import java.time.Instant;
import java.time.LocalDate;
import java.util.List;
import java.util.Optional;
import java.util.UUID;

import org.springframework.beans.factory.annotation.Qualifier;
import org.springframework.dao.DuplicateKeyException;
import org.springframework.jdbc.core.simple.JdbcClient;
import org.springframework.stereotype.Repository;

import tz.healthcare.modules.professional.domain.enums.LookupOutcome;
import tz.healthcare.modules.professional.domain.enums.Profession;
import tz.healthcare.modules.professional.domain.enums.ProfessionalStatus;
import tz.healthcare.modules.professional.domain.model.ProfessionalProfile;
import tz.healthcare.modules.professional.domain.model.ProfessionalRegistration;
import tz.healthcare.modules.professional.domain.model.RegistryLookup;
import tz.healthcare.modules.professional.domain.repository.ProfessionalRepository;
import tz.healthcare.shared.error.DomainExceptions.Conflict;
import tz.healthcare.shared.model.Jurisdiction;

/** Professional registry on the professionals module's own database role. All values are bound parameters. */
@Repository
class JdbcProfessionalRepository implements ProfessionalRepository {

	private static final String PROFILE_COLUMNS = """
			id, user_id, profession_code, jurisdiction, display_name, qualification_summary, profile_status,
			duplicate_claim, submitted_at, decided_at""";

	private final JdbcClient jdbc;

	JdbcProfessionalRepository(@Qualifier("professionalsJdbc") JdbcClient jdbc) {
		this.jdbc = jdbc;
	}

	@Override
	public void insertLookup(RegistryLookup l) {
		jdbc.sql("""
				INSERT INTO professionals.registry_lookups (id, user_id, profession_code, jurisdiction, authority_code,
				    registration_number_enc, registration_number_bidx, outcome, expires_at)
				VALUES (:id, :u, :prof, :jur, :auth, :enc, :bidx, :outcome, :exp)""")
				.param("id", l.id()).param("u", l.userId()).param("prof", l.profession().name())
				.param("jur", l.jurisdiction().code()).param("auth", l.authorityCode()).param("enc", l.numberEnc())
				.param("bidx", l.numberBlindIndex()).param("outcome", l.outcome().name())
				.param("exp", Timestamp.from(l.expiresAt())).update();
	}

	@Override
	public Optional<RegistryLookup> findLookup(UUID id) {
		return jdbc.sql("""
				SELECT id, user_id, profession_code, jurisdiction, authority_code, registration_number_enc,
				       registration_number_bidx, outcome, expires_at, used_at
				FROM professionals.registry_lookups WHERE id = :id""").param("id", id)
				.query((rs, n) -> new RegistryLookup(rs.getObject("id", UUID.class), rs.getObject("user_id", UUID.class),
						Profession.valueOf(rs.getString("profession_code")),
						Jurisdiction.fromCode(rs.getString("jurisdiction")), rs.getString("authority_code"),
						rs.getString("registration_number_enc"), rs.getString("registration_number_bidx"),
						LookupOutcome.valueOf(rs.getString("outcome")), rs.getTimestamp("expires_at").toInstant(),
						instant(rs, "used_at")))
				.optional();
	}

	@Override
	public boolean markLookupUsed(UUID id, Instant at) {
		return jdbc.sql("UPDATE professionals.registry_lookups SET used_at = :at WHERE id = :id AND used_at IS NULL")
				.param("at", Timestamp.from(at)).param("id", id).update() == 1;
	}

	@Override
	public boolean existsOtherClaim(String authorityCode, String numberBlindIndex) {
		return jdbc.sql("""
				SELECT EXISTS (
				  SELECT 1 FROM professionals.professional_registrations r
				  JOIN professionals.professional_profiles p ON p.id = r.professional_id
				  WHERE r.authority_code = :a AND r.registration_number_bidx = :b AND p.profile_status <> 'REJECTED')""")
				.param("a", authorityCode).param("b", numberBlindIndex).query(Boolean.class).single();
	}

	@Override
	public void insertProfile(ProfessionalProfile p) {
		jdbc.sql("""
				INSERT INTO professionals.professional_profiles (id, user_id, profession_code, jurisdiction, display_name,
				    qualification_summary, profile_status, duplicate_claim, submitted_at)
				VALUES (:id, :u, :prof, :jur, :name, :summary, :status, :dup, :at)""")
				.param("id", p.id()).param("u", p.userId()).param("prof", p.profession().name())
				.param("jur", p.jurisdiction().code()).param("name", p.displayName())
				.param("summary", p.qualificationSummary()).param("status", p.status().name())
				.param("dup", p.duplicateClaim()).param("at", Timestamp.from(p.submittedAt())).update();
	}

	@Override
	public void insertRegistration(ProfessionalRegistration r) {
		jdbc.sql("""
				INSERT INTO professionals.professional_registrations (id, professional_id, authority_code,
				    registration_number_enc, registration_number_bidx, normalized_status, is_verified)
				VALUES (:id, :pid, :auth, :enc, :bidx, :ns, false)""")
				.param("id", UUID.randomUUID()).param("pid", r.professionalId()).param("auth", r.authorityCode())
				.param("enc", r.numberEnc()).param("bidx", r.numberBlindIndex()).param("ns", r.normalizedStatus())
				.update();
	}

	@Override
	public Optional<ProfessionalProfile> findProfileByUser(UUID userId) {
		return jdbc.sql("SELECT " + PROFILE_COLUMNS + " FROM professionals.professional_profiles WHERE user_id = :u")
				.param("u", userId).query(JdbcProfessionalRepository::profile).optional();
	}

	@Override
	public List<tz.healthcare.shared.ports.ProfessionalCatalogue.Discoverable> findDiscoverable(
			java.util.Collection<UUID> ids, String professionCode) {
		if (ids.isEmpty()) {
			return List.of();
		}
		return jdbc.sql("""
				SELECT p.id, p.display_name, p.profession_code, p.jurisdiction
				  FROM professionals.professional_profiles p
				  JOIN professionals.professional_registrations r ON r.professional_id = p.id
				 WHERE p.id IN (:ids)
				   AND p.profile_status = 'VERIFIED'
				   AND r.is_verified AND r.normalized_status = 'ACTIVE'
				   AND (r.valid_to IS NULL OR r.valid_to >= CURRENT_DATE)
				   AND (CAST(:profession AS varchar) IS NULL OR p.profession_code = :profession)
				 ORDER BY p.display_name, p.id""").param("ids", ids).param("profession", professionCode)
				.query((rs, n) -> new tz.healthcare.shared.ports.ProfessionalCatalogue.Discoverable(
						rs.getObject("id", UUID.class), rs.getString("display_name"), rs.getString("profession_code"),
						rs.getString("jurisdiction")))
				.list();
	}

	@Override
	public Optional<ProfessionalProfile> findProfile(UUID id) {
		return jdbc.sql("SELECT " + PROFILE_COLUMNS + " FROM professionals.professional_profiles WHERE id = :id")
				.param("id", id).query(JdbcProfessionalRepository::profile).optional();
	}

	@Override
	public Optional<ProfessionalRegistration> findRegistration(UUID professionalId) {
		return jdbc.sql("""
				SELECT professional_id, authority_code, registration_number_enc, registration_number_bidx,
				       normalized_status, valid_to, source_checked_at, source_reference, restrictions, is_verified
				FROM professionals.professional_registrations WHERE professional_id = :id""")
				.param("id", professionalId)
				.query((rs, n) -> {
					Date validTo = rs.getDate("valid_to");
					return new ProfessionalRegistration(rs.getObject("professional_id", UUID.class),
							rs.getString("authority_code"), rs.getString("registration_number_enc"),
							rs.getString("registration_number_bidx"), rs.getString("normalized_status"),
							validTo == null ? null : validTo.toLocalDate(), instant(rs, "source_checked_at"),
							rs.getString("source_reference"), rs.getString("restrictions"),
							rs.getBoolean("is_verified"));
				}).optional();
	}

	@Override
	public List<ProfessionalProfile> findByStatus(ProfessionalStatus status, int limit, int offset) {
		return jdbc.sql("SELECT " + PROFILE_COLUMNS + """
				 FROM professionals.professional_profiles WHERE profile_status = :s
				ORDER BY submitted_at, id LIMIT :limit OFFSET :offset""").param("s", status.name())
				.param("limit", limit).param("offset", offset).query(JdbcProfessionalRepository::profile).list();
	}

	@Override
	public boolean transition(UUID id, ProfessionalStatus from, ProfessionalStatus to, Instant decidedAt) {
		return jdbc.sql("""
				UPDATE professionals.professional_profiles
				   SET profile_status = :to, decided_at = :at, version = version + 1
				 WHERE id = :id AND profile_status = :from""").param("to", to.name())
				.param("at", Timestamp.from(decidedAt)).param("id", id).param("from", from.name()).update() == 1;
	}

	@Override
	public boolean resubmit(UUID id, String qualificationSummary, Instant at) {
		return jdbc.sql("""
				UPDATE professionals.professional_profiles
				   SET profile_status = 'SUBMITTED', qualification_summary = :summary, submitted_at = :at,
				       version = version + 1
				 WHERE id = :id AND profile_status = 'INFO_REQUESTED'""").param("summary", qualificationSummary)
				.param("at", Timestamp.from(at)).param("id", id).update() == 1;
	}

	@Override
	public void markVerified(UUID professionalId, LocalDate validTo, String sourceReference, String restrictions,
			Instant checkedAt) {
		try {
			jdbc.sql("""
					UPDATE professionals.professional_registrations
					   SET normalized_status = 'ACTIVE', raw_status = 'MANUALLY_VERIFIED', valid_to = :vt,
					       source_reference = :src, restrictions = :res, source_checked_at = :at, is_verified = true
					 WHERE professional_id = :id""").param("vt", Date.valueOf(validTo)).param("src", sourceReference)
					.param("res", restrictions).param("at", Timestamp.from(checkedAt)).param("id", professionalId)
					.update();
		}
		catch (DuplicateKeyException ex) {
			throw new Conflict("Another professional is already verified with this registration number.");
		}
	}

	@Override
	public void markNotVerified(UUID professionalId, String normalizedStatus) {
		jdbc.sql("""
				UPDATE professionals.professional_registrations SET is_verified = false, normalized_status = :ns
				 WHERE professional_id = :id""").param("ns", normalizedStatus).param("id", professionalId).update();
	}

	@Override
	public void insertEvent(UUID professionalId, String eventType, UUID actorUserId, String sourceReference,
			String reason, ProfessionalStatus outcomeStatus) {
		jdbc.sql("""
				INSERT INTO professionals.professional_verification_events (id, professional_id, event_type,
				    actor_user_id, source_reference, reason, outcome_status)
				VALUES (:id, :pid, :type, :actor, :src, :reason, :status)""").param("id", UUID.randomUUID())
				.param("pid", professionalId).param("type", eventType).param("actor", actorUserId)
				.param("src", sourceReference).param("reason", reason).param("status", outcomeStatus.name()).update();
	}

	private static ProfessionalProfile profile(ResultSet rs, int n) throws SQLException {
		return new ProfessionalProfile(rs.getObject("id", UUID.class), rs.getObject("user_id", UUID.class),
				Profession.valueOf(rs.getString("profession_code")), Jurisdiction.fromCode(rs.getString("jurisdiction")),
				rs.getString("display_name"), rs.getString("qualification_summary"),
				ProfessionalStatus.valueOf(rs.getString("profile_status")), rs.getBoolean("duplicate_claim"),
				rs.getTimestamp("submitted_at").toInstant(), instant(rs, "decided_at"));
	}

	private static Instant instant(ResultSet rs, String column) throws SQLException {
		Timestamp t = rs.getTimestamp(column);
		return t == null ? null : t.toInstant();
	}
}
