package tz.healthcare.modules.patient.infrastructure.persistence.adapter;

import java.sql.Timestamp;
import java.util.Optional;
import java.util.UUID;

import org.springframework.beans.factory.annotation.Qualifier;
import org.springframework.jdbc.core.simple.JdbcClient;
import org.springframework.stereotype.Repository;

import tz.healthcare.modules.patient.domain.model.EncryptedIdentity;
import tz.healthcare.modules.patient.domain.model.PatientProfile;
import tz.healthcare.modules.patient.domain.repository.PatientRepository;

/** Patient registry on the patients module's own database role. All values are bound parameters. */
@Repository
class JdbcPatientRepository implements PatientRepository {

	private final JdbcClient jdbc;

	JdbcPatientRepository(@Qualifier("patientsJdbc") JdbcClient jdbc) {
		this.jdbc = jdbc;
	}

	@Override
	public Optional<UUID> findUserId(UUID patientId) {
		return jdbc.sql("SELECT user_id FROM patients.patient_profiles WHERE id = :id AND profile_status = 'ACTIVE'")
				.param("id", patientId).query((rs, n) -> rs.getObject("user_id", UUID.class)).optional();
	}

	@Override
	public Optional<PatientProfile> findByUserId(UUID userId) {
		return jdbc.sql("""
				SELECT id, user_id, patient_public_id, preferred_language, profile_status, privacy_notice_version,
				       privacy_notice_accepted_at
				FROM patients.patient_profiles WHERE user_id = :u""").param("u", userId)
				.query((rs, n) -> new PatientProfile(rs.getObject("id", UUID.class),
						rs.getObject("user_id", UUID.class), rs.getString("patient_public_id"),
						rs.getString("preferred_language"), rs.getString("profile_status"),
						rs.getString("privacy_notice_version"),
						rs.getTimestamp("privacy_notice_accepted_at").toInstant()))
				.optional();
	}

	@Override
	public boolean insertProfile(PatientProfile p) {
		return jdbc.sql("""
				INSERT INTO patients.patient_profiles (id, user_id, patient_public_id, preferred_language,
				    profile_status, privacy_notice_version, privacy_notice_accepted_at)
				SELECT :id, :u, :pid, :lang, :status, :nv, :at
				 WHERE NOT EXISTS (SELECT 1 FROM patients.dependants WHERE patient_public_id = :pid)
				ON CONFLICT DO NOTHING""").param("id", p.id()).param("u", p.userId()).param("pid", p.publicId())
				.param("lang", p.preferredLanguage()).param("status", p.status())
				.param("nv", p.privacyNoticeVersion()).param("at", Timestamp.from(p.privacyNoticeAcceptedAt()))
				.update() == 1;
	}

	@Override
	public void insertIdentity(UUID patientId, EncryptedIdentity i) {
		jdbc.sql("""
				INSERT INTO patients.patient_identity (patient_id, legal_name_enc, date_of_birth_enc, phone_enc, phone_bidx)
				VALUES (:id, :n, :d, :p, :b)""").param("id", patientId).param("n", i.legalNameEnc())
				.param("d", i.dateOfBirthEnc()).param("p", i.phoneEnc()).param("b", i.phoneBlindIndex()).update();
	}

	@Override
	public Optional<EncryptedIdentity> findIdentity(UUID patientId) {
		return jdbc.sql("""
				SELECT legal_name_enc, date_of_birth_enc, phone_enc, phone_bidx
				FROM patients.patient_identity WHERE patient_id = :id""").param("id", patientId)
				.query((rs, n) -> new EncryptedIdentity(rs.getString("legal_name_enc"),
						rs.getString("date_of_birth_enc"), rs.getString("phone_enc"), rs.getString("phone_bidx")))
				.optional();
	}
}
