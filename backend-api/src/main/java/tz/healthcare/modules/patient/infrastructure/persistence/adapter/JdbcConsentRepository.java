package tz.healthcare.modules.patient.infrastructure.persistence.adapter;

import java.sql.Timestamp;
import java.time.Instant;
import java.util.List;
import java.util.UUID;

import org.springframework.beans.factory.annotation.Qualifier;
import org.springframework.jdbc.core.simple.JdbcClient;
import org.springframework.stereotype.Repository;

import tz.healthcare.modules.patient.domain.enums.ConsentPurpose;
import tz.healthcare.modules.patient.domain.model.ConsentState;
import tz.healthcare.modules.patient.domain.repository.ConsentRepository;

@Repository
class JdbcConsentRepository implements ConsentRepository {

	private final JdbcClient jdbc;

	JdbcConsentRepository(@Qualifier("patientsJdbc") JdbcClient jdbc) {
		this.jdbc = jdbc;
	}

	@Override
	public void append(UUID patientId, ConsentPurpose purpose, boolean granted, String noticeVersion, Instant at) {
		jdbc.sql("""
				INSERT INTO patients.consent_records (id, patient_id, purpose, notice_version, lawful_basis, status,
				    captured_at)
				VALUES (:id, :p, :purpose, :nv, 'CONSENT', :status, :at)""").param("id", UUID.randomUUID())
				.param("p", patientId).param("purpose", purpose.name()).param("nv", noticeVersion)
				.param("status", granted ? "GRANTED" : "WITHDRAWN").param("at", Timestamp.from(at)).update();
	}

	@Override
	public List<ConsentState> latest(UUID patientId) {
		return jdbc.sql("""
				SELECT DISTINCT ON (purpose) purpose, status, notice_version, captured_at
				  FROM patients.consent_records WHERE patient_id = :p
				 ORDER BY purpose, captured_at DESC, id""").param("p", patientId)
				.query((rs, n) -> new ConsentState(ConsentPurpose.valueOf(rs.getString("purpose")),
						"GRANTED".equals(rs.getString("status")), rs.getString("notice_version"),
						rs.getTimestamp("captured_at").toInstant()))
				.list();
	}
}
