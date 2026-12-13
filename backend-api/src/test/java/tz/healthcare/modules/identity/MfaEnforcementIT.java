package tz.healthcare.modules.identity;

import static org.assertj.core.api.Assertions.assertThat;
import static org.springframework.test.web.servlet.request.MockMvcRequestBuilders.get;
import static org.springframework.test.web.servlet.request.MockMvcRequestBuilders.post;
import static org.springframework.test.web.servlet.request.MockMvcRequestBuilders.put;
import static org.springframework.test.web.servlet.result.MockMvcResultMatchers.jsonPath;
import static org.springframework.test.web.servlet.result.MockMvcResultMatchers.status;

import java.util.UUID;

import org.junit.jupiter.api.Test;
import org.junit.jupiter.params.ParameterizedTest;
import org.junit.jupiter.params.provider.NullSource;
import org.junit.jupiter.params.provider.ValueSource;

import tz.healthcare.IntegrationTestBase;
import tz.healthcare.shared.security.Role;

/**
 * Staff roles count only for a token that shows a second factor (acr 2). The roles are held in the platform
 * database, so Keycloak cannot decide this; the backend does, from the signed token.
 */
class MfaEnforcementIT extends IntegrationTestBase {

	@Test
	void aStaffMember_withAPasswordOnlyToken_isAnOrdinaryUser_andStaffEndpointsAreForbidden() throws Exception {
		String subject = newSubject();
		UUID id = grant(subject, Role.COMPLIANCE_OFFICER);

		// With a second factor the role applies.
		mvc.perform(as(get("/api/v1/audit/events"), subject)).andExpect(status().isOk());
		mvc.perform(as(get("/api/v1/users/me"), subject)).andExpect(status().isOk())
				.andExpect(jsonPath("$.roles[0]").value("COMPLIANCE_OFFICER"));

		// With the password alone it does not: the account works, the role is not applied, and the refusal is audited.
		long before = auditCount("ACCESS_DENIED", id);
		mvc.perform(asWithAcr(get("/api/v1/audit/events"), subject, "1")).andExpect(status().isForbidden());
		mvc.perform(asWithAcr(get("/api/v1/audit/chain-verification"), subject, "1")).andExpect(status().isForbidden());
		mvc.perform(asWithAcr(get("/api/v1/users/me"), subject, "1")).andExpect(status().isOk())
				.andExpect(jsonPath("$.roles").isEmpty());
		assertThat(auditCount("ACCESS_DENIED", id)).isEqualTo(before + 2);
	}

	@ParameterizedTest
	@NullSource
	@ValueSource(strings = { "", "0", "1", "abc", "2; 1", "02", "-2", "٢", "99999999999" })
	void anyTokenThatDoesNotClearlyShowLevelTwo_losesTheStaffRole(String acr) throws Exception {
		String subject = newSubject();
		grant(subject, Role.COMPLIANCE_OFFICER);
		mvc.perform(asWithAcr(get("/api/v1/audit/events"), subject, acr)).andExpect(status().isForbidden());
	}

	@ParameterizedTest
	@ValueSource(strings = { "2", "3", "9" })
	void levelTwoOrHigher_keepsTheStaffRole(String acr) throws Exception {
		String subject = newSubject();
		grant(subject, Role.COMPLIANCE_OFFICER);
		mvc.perform(asWithAcr(get("/api/v1/audit/events"), subject, acr)).andExpect(status().isOk());
	}

	@Test
	void everyKindOfStaffAction_isRefusedOnAPasswordOnlyToken() throws Exception {
		String admin = newSubject();
		String officer = newSubject();
		String target = newSubject();
		grant(admin, Role.PLATFORM_ADMIN);
		grant(officer, Role.VERIFICATION_OFFICER);
		UUID targetId = userId(target);

		// Granting roles is a platform administrator action.
		mvc.perform(asWithAcr(put("/api/v1/admin/users/" + targetId + "/roles/SUPPORT_AGENT"), admin, "1"))
				.andExpect(status().isForbidden());
		mvc.perform(as(put("/api/v1/admin/users/" + targetId + "/roles/SUPPORT_AGENT"), admin))
				.andExpect(status().is2xxSuccessful());

		// Deciding applications is a verification officer action.
		for (String path : new String[] { "/api/v1/admin/facility-verifications",
				"/api/v1/admin/professional-verifications" }) {
			mvc.perform(asWithAcr(get(path), officer, "1")).andExpect(status().isForbidden());
			mvc.perform(as(get(path), officer)).andExpect(status().isOk());
		}
		mvc.perform(json(asWithAcr(post("/api/v1/admin/facility-verifications/" + UUID.randomUUID() + "/decision"),
				officer, "1"), "{\"decision\":\"APPROVE\",\"sourceReference\":\"anything at all\"}"))
				.andExpect(status().isForbidden());
	}

	@Test
	void aPasswordOnlyToken_doesNotHurtOrdinaryUsers() throws Exception {
		String subject = newSubject();
		mvc.perform(asWithAcr(get("/api/v1/users/me"), subject, "1")).andExpect(status().isOk());
		mvc.perform(asWithAcr(get("/api/v1/patients/me"), subject, null)).andExpect(status().isNotFound());
	}
}
