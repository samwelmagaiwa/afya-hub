package tz.healthcare.modules.compliance;

import static org.assertj.core.api.Assertions.assertThat;
import static org.assertj.core.api.Assertions.assertThatThrownBy;
import static org.springframework.test.web.servlet.request.MockMvcRequestBuilders.get;
import static org.springframework.test.web.servlet.request.MockMvcRequestBuilders.post;
import static org.springframework.test.web.servlet.result.MockMvcResultMatchers.jsonPath;
import static org.springframework.test.web.servlet.result.MockMvcResultMatchers.status;

import java.util.UUID;

import org.junit.jupiter.api.Test;
import org.springframework.dao.DataAccessException;

import tz.healthcare.IntegrationTestBase;
import tz.healthcare.shared.security.Role;

/** Threat model PHASE1_THREAT_MODEL.md: the audit trail is readable only by compliance roles, append-only, and tamper-evident. */
class AuditIntegrityIT extends IntegrationTestBase {

	@Test
	void onlyComplianceRoles_canReadAudit_andPlatformAdminsCannot() throws Exception {
		String admin = newSubject();
		grant(admin, Role.PLATFORM_ADMIN);
		String nobody = newSubject();
		String officer = newSubject();
		UUID officerId = grant(officer, Role.COMPLIANCE_OFFICER);
		mvc.perform(as(get("/api/v1/audit/events"), admin)).andExpect(status().isForbidden());
		mvc.perform(as(get("/api/v1/audit/events"), nobody)).andExpect(status().isForbidden());
		mvc.perform(as(get("/api/v1/audit/events").param("size", "5"), officer)).andExpect(status().isOk())
				.andExpect(jsonPath("$").isNotEmpty());
		// Reading the audit trail is itself audited.
		assertThat(auditCount("AUDIT_READ", officerId)).isEqualTo(1);
	}

	@Test
	void queries_areValidated() throws Exception {
		String officer = newSubject();
		grant(officer, Role.COMPLIANCE_OFFICER);
		mvc.perform(as(get("/api/v1/audit/events").param("size", "100000"), officer)).andExpect(status().isBadRequest());
		mvc.perform(as(get("/api/v1/audit/events").param("action", "x'; drop table audit.audit_events;--"), officer))
				.andExpect(status().isBadRequest());
		mvc.perform(as(get("/api/v1/audit/events").param("before", "-5"), officer)).andExpect(status().isBadRequest());
	}

	@Test
	void theTrail_cannotBeChanged_evenWithFullDatabaseRights() {
		assertThatThrownBy(() -> jdbc.update("update audit.audit_events set action = 'FORGED'"))
				.isInstanceOf(DataAccessException.class).rootCause().hasMessageContaining("append-only");
		assertThatThrownBy(() -> jdbc.update("delete from audit.audit_events")).isInstanceOf(DataAccessException.class);
		assertThatThrownBy(() -> jdbc.execute("truncate audit.audit_events")).isInstanceOf(DataAccessException.class);
	}

	@Test
	void anEditThatBypassesTheTrigger_isFoundByTheChainCheck() throws Exception {
		String officer = newSubject();
		grant(officer, Role.COMPLIANCE_OFFICER);
		mvc.perform(as(get("/api/v1/users/me"), newSubject())).andExpect(status().isOk());
		mvc.perform(as(get("/api/v1/audit/chain-verification"), officer)).andExpect(status().isOk())
				.andExpect(jsonPath("$.intact").value(true)).andExpect(jsonPath("$.eventsChecked").isNumber());

		Long seq = jdbc.queryForObject("select min(seq) + 1 from audit.audit_events", Long.class);
		String original = jdbc.queryForObject("select action from audit.audit_events where seq = ?", String.class, seq);
		try {
			jdbc.execute("alter table audit.audit_events disable trigger audit_events_no_update");
			jdbc.update("update audit.audit_events set action = 'FORGED_ACTION' where seq = ?", seq);
			mvc.perform(as(get("/api/v1/audit/chain-verification"), officer)).andExpect(status().isOk())
					.andExpect(jsonPath("$.intact").value(false)).andExpect(jsonPath("$.firstBrokenSeq").value(seq));
		}
		finally {
			jdbc.update("update audit.audit_events set action = ? where seq = ?", original, seq);
			jdbc.execute("alter table audit.audit_events enable trigger audit_events_no_update");
		}
		mvc.perform(as(get("/api/v1/audit/chain-verification"), officer)).andExpect(jsonPath("$.intact").value(true));
		assertThatThrownBy(() -> jdbc.update("update audit.audit_events set action = 'FORGED'"))
				.isInstanceOf(DataAccessException.class);
	}

	@Test
	void everyAuditedAction_leavesAnEntryWithTheActor() throws Exception {
		String sub = newSubject();
		UUID id = userId(sub);
		mvc.perform(json(as(post("/api/v1/patients/me"), sub), """
				{"legalName":"Asha Mwakyusa","dateOfBirth":"1990-05-01","phone":"+255712345678","preferredLanguage":"sw",
				 "privacyNoticeVersion":"test-1"}""")).andExpect(status().isCreated());
		assertThat(auditCount("PATIENT_REGISTERED", id)).isEqualTo(1);
		String row = jdbc.queryForObject("select e::text from audit.audit_events e where action = 'PATIENT_REGISTERED' "
				+ "and actor_user_id = ?", String.class, id);
		assertThat(row).doesNotContain("Asha").doesNotContain("255712345678").doesNotContain("1990-05-01");
	}
}
