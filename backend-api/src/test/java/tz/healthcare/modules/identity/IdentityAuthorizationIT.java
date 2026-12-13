package tz.healthcare.modules.identity;

import static org.assertj.core.api.Assertions.assertThat;
import static org.springframework.test.web.servlet.request.MockMvcRequestBuilders.delete;
import static org.springframework.test.web.servlet.request.MockMvcRequestBuilders.get;
import static org.springframework.test.web.servlet.request.MockMvcRequestBuilders.post;
import static org.springframework.test.web.servlet.request.MockMvcRequestBuilders.put;
import static org.springframework.test.web.servlet.result.MockMvcResultMatchers.jsonPath;
import static org.springframework.test.web.servlet.result.MockMvcResultMatchers.status;

import java.util.UUID;

import org.junit.jupiter.api.Test;

import tz.healthcare.IntegrationTestBase;
import tz.healthcare.shared.security.Role;

/**
 * See PHASE1_THREAT_MODEL.md: forged roles, privilege escalation, suspended accounts, denied access not recorded.
 * Roles live only in the platform database; nothing in a token can grant one.
 */
class IdentityAuthorizationIT extends IntegrationTestBase {

	@Test
	void noToken_is401() throws Exception {
		mvc.perform(get("/api/v1/users/me")).andExpect(status().isUnauthorized());
	}

	@Test
	void firstSight_createsAnAccountWithNoRoles_andRecordsIt() throws Exception {
		String subject = newSubject();
		mvc.perform(as(get("/api/v1/users/me"), subject)).andExpect(status().isOk())
				.andExpect(jsonPath("$.status").value("ACTIVE")).andExpect(jsonPath("$.roles").isEmpty());
		Long events = jdbc.queryForObject("select count(*) from audit.audit_events where action = 'USER_PROVISIONED'"
				+ " and details like ?", Long.class, "%" + "%");
		assertThat(events).isPositive();
	}

	@Test
	void aRoleClaimInsideTheToken_grantsNothing() throws Exception {
		String subject = newSubject();
		mvc.perform(as(get("/api/v1/admin/users/by-subject/someone"), subject + "|PLATFORM_ADMIN"))
				.andExpect(status().isForbidden());
		mvc.perform(as(get("/api/v1/users/me"), subject + "|PLATFORM_ADMIN")).andExpect(jsonPath("$.roles").isEmpty());
	}

	@Test
	void everyPrivilegedEndpoint_isForbiddenToAnAccountWithoutTheRole() throws Exception {
		String subject = newSubject();
		userId(subject);
		for (String path : new String[] { "/api/v1/admin/users/by-subject/someone",
				"/api/v1/admin/professional-verifications", "/api/v1/admin/facility-verifications",
				"/api/v1/audit/events", "/api/v1/audit/chain-verification" }) {
			mvc.perform(as(get(path), subject)).andExpect(status().isForbidden());
		}
	}

	@Test
	void aDeniedRequest_isRecordedInTheAuditTrail_withoutDetailsOfWhy() throws Exception {
		String subject = newSubject();
		UUID id = userId(subject);
		String responseBody = body(mvc.perform(as(get("/api/v1/audit/events"), subject)).andExpect(status().isForbidden()));
		assertThat(responseBody).doesNotContain("COMPLIANCE_OFFICER").doesNotContain("hasAnyRole");
		assertThat(auditCount("ACCESS_DENIED", id)).isEqualTo(1);
	}

	@Test
	void theAuditTrail_keepsToTheMinimum_noUrlsNoIdentifiersInDenials() throws Exception {
		String subject = newSubject();
		UUID id = userId(subject);
		UUID someFacility = UUID.randomUUID();
		mvc.perform(json(as(post("/api/v1/admin/facility-verifications/" + someFacility + "/decision?secret=abc123"), subject),
				"{\"decision\":\"APPROVE\",\"sourceReference\":\"anything at all\"}")).andExpect(status().isForbidden());
		String details = jdbc.queryForObject("select details from audit.audit_events where action = 'ACCESS_DENIED' "
				+ "and actor_user_id = ? order by seq desc limit 1", String.class, id);
		assertThat(details).doesNotContain(someFacility.toString()).doesNotContain("abc123").doesNotContain("secret");
		assertThat(details).contains("/api/v1/admin/facility-verifications/{id}/decision");
		// Entries that need no detail carry none: the action name, actor and resource say what happened.
		assertThat(jdbc.queryForObject("select count(*) from audit.audit_events where action in ('FACILITY_SUBMITTED', "
				+ "'PROFESSIONAL_SUBMITTED', 'PATIENT_REGISTERED', 'REGISTRY_LOOKUP', 'AUDIT_READ', 'AFFILIATION_REQUESTED') "
				+ "and details <> '{}'", Long.class)).isZero();
	}

	@Test
	void adminGrantsAndRevokes_andTheEffectIsImmediate() throws Exception {
		String adminSub = newSubject();
		String userSub = newSubject();
		UUID admin = grant(adminSub, Role.PLATFORM_ADMIN);
		UUID user = userId(userSub);

		mvc.perform(as(get("/api/v1/admin/professional-verifications"), userSub)).andExpect(status().isForbidden());
		mvc.perform(as(put("/api/v1/admin/users/" + user + "/roles/VERIFICATION_OFFICER"), adminSub))
				.andExpect(status().isOk()).andExpect(jsonPath("$.roles[0]").value("VERIFICATION_OFFICER"));
		mvc.perform(as(get("/api/v1/admin/professional-verifications"), userSub)).andExpect(status().isOk());
		assertThat(auditCount("ROLE_GRANTED", admin)).isEqualTo(1);

		mvc.perform(as(delete("/api/v1/admin/users/" + user + "/roles/VERIFICATION_OFFICER"), adminSub))
				.andExpect(status().isOk());
		mvc.perform(as(get("/api/v1/admin/professional-verifications"), userSub)).andExpect(status().isForbidden());
		assertThat(auditCount("ROLE_REVOKED", admin)).isEqualTo(1);
	}

	@Test
	void nobodyButAnAdminCanGrantRoles_soAUserCannotEscalateThemself() throws Exception {
		String attacker = newSubject();
		UUID attackerId = userId(attacker);
		mvc.perform(as(put("/api/v1/admin/users/" + attackerId + "/roles/PLATFORM_ADMIN"), attacker))
				.andExpect(status().isForbidden());
		// Even a compliance officer, who is privileged, cannot grant roles.
		String officer = newSubject();
		UUID officerId = grant(officer, Role.COMPLIANCE_OFFICER);
		mvc.perform(as(put("/api/v1/admin/users/" + officerId + "/roles/PLATFORM_ADMIN"), officer))
				.andExpect(status().isForbidden());
		assertThat(jdbc.queryForList("select role_code from identity.user_roles where user_id = ?", String.class,
				attackerId)).isEmpty();
	}

	@Test
	void anAdminCannotChangeTheirOwnRoles_orSuspendThemself() throws Exception {
		String adminSub = newSubject();
		UUID admin = grant(adminSub, Role.PLATFORM_ADMIN);
		mvc.perform(as(put("/api/v1/admin/users/" + admin + "/roles/COMPLIANCE_OFFICER"), adminSub))
				.andExpect(status().isForbidden());
		mvc.perform(as(delete("/api/v1/admin/users/" + admin + "/roles/PLATFORM_ADMIN"), adminSub))
				.andExpect(status().isForbidden());
		mvc.perform(as(post("/api/v1/admin/users/" + admin + "/suspension"), adminSub)).andExpect(status().isForbidden());
		// Each refused attempt is a security event in the audit trail, not only refusals by the security layer.
		assertThat(auditCount("ACCESS_DENIED", admin)).isEqualTo(3);
	}

	@Test
	void unknownRoleOrUnknownUser_isRefusedCleanly() throws Exception {
		String adminSub = newSubject();
		grant(adminSub, Role.PLATFORM_ADMIN);
		mvc.perform(as(put("/api/v1/admin/users/" + UUID.randomUUID() + "/roles/PLATFORM_ADMIN"), adminSub))
				.andExpect(status().isNotFound());
		UUID target = userId(newSubject());
		mvc.perform(as(put("/api/v1/admin/users/" + target + "/roles/GOD_MODE"), adminSub))
				.andExpect(status().isBadRequest());
		mvc.perform(as(get("/api/v1/admin/users/by-subject/bad subject;--"), adminSub))
				.andExpect(status().is4xxClientError());
	}

	@Test
	void aSuspendedAccount_isRejectedEvenWithAValidToken_untilReactivated() throws Exception {
		String adminSub = newSubject();
		String userSub = newSubject();
		grant(adminSub, Role.PLATFORM_ADMIN);
		UUID user = userId(userSub);

		mvc.perform(as(post("/api/v1/admin/users/" + user + "/suspension"), adminSub)).andExpect(status().isOk())
				.andExpect(jsonPath("$.status").value("SUSPENDED"));
		mvc.perform(as(get("/api/v1/users/me"), userSub)).andExpect(status().isUnauthorized());

		mvc.perform(as(org.springframework.test.web.servlet.request.MockMvcRequestBuilders.delete(
				"/api/v1/admin/users/" + user + "/suspension"), adminSub)).andExpect(status().isOk());
		mvc.perform(as(get("/api/v1/users/me"), userSub)).andExpect(status().isOk());
	}

	@Test
	void changingTheRolesOfASuspendedAccount_isRefused() throws Exception {
		String adminSub = newSubject();
		grant(adminSub, Role.PLATFORM_ADMIN);
		UUID user = userId(newSubject());
		mvc.perform(as(post("/api/v1/admin/users/" + user + "/suspension"), adminSub)).andExpect(status().isOk());
		mvc.perform(as(put("/api/v1/admin/users/" + user + "/roles/SUPPORT_AGENT"), adminSub))
				.andExpect(status().isUnprocessableContent());
	}

	@Test
	void aSubjectThatIsNotInTheAllowedShape_isRejected() throws Exception {
		mvc.perform(get("/api/v1/users/me").header("Authorization", "Bearer " + token("bad subject with spaces")))
				.andExpect(status().isUnauthorized());
		mvc.perform(get("/api/v1/users/me").header("Authorization", "Bearer " + token("x".repeat(65))))
				.andExpect(status().isUnauthorized());
	}
}
