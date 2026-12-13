package tz.healthcare.modules.emergency;

import static org.springframework.test.web.servlet.request.MockMvcRequestBuilders.get;
import static org.springframework.test.web.servlet.request.MockMvcRequestBuilders.post;
import static org.springframework.test.web.servlet.result.MockMvcResultMatchers.header;
import static org.springframework.test.web.servlet.result.MockMvcResultMatchers.jsonPath;
import static org.springframework.test.web.servlet.result.MockMvcResultMatchers.status;

import org.junit.jupiter.api.Test;

import tz.healthcare.IntegrationTestBase;

/** Threat model PHASE1_THREAT_MODEL.md: the emergency page is reachable without an account, and nothing else is. */
class EmergencyGuidanceIT extends IntegrationTestBase {

	@Test
	void anonymousCaller_getsSwahiliGuidance_withNoInventedNumber() throws Exception {
		mvc.perform(get("/api/v1/public/emergency-guidance")).andExpect(status().isOk())
				.andExpect(jsonPath("$.language").value("sw"))
				.andExpect(jsonPath("$.reviewStatus").value("PENDING_CLINICAL_APPROVAL"))
				.andExpect(jsonPath("$.emergencyNumber").doesNotExist())
				.andExpect(jsonPath("$.steps").isNotEmpty())
				.andExpect(header().string("X-Content-Type-Options", "nosniff"));
	}

	@Test
	void english_isAvailable() throws Exception {
		mvc.perform(get("/api/v1/public/emergency-guidance").param("lang", "en")).andExpect(status().isOk())
				.andExpect(jsonPath("$.language").value("en"));
	}

	@Test
	void unsupportedOrHostileLanguage_isRefused() throws Exception {
		for (String lang : new String[] { "fr", "../../etc/passwd", "sw' OR '1'='1", "<script>" }) {
			mvc.perform(get("/api/v1/public/emergency-guidance").param("lang", lang))
					.andExpect(status().isBadRequest());
		}
	}

	@Test
	void aStaleOrInvalidToken_doesNotBlockTheEmergencyPage() throws Exception {
		// A phone often still holds an expired token. It must not stand between a person and the guidance.
		mvc.perform(get("/api/v1/public/emergency-guidance").header("Authorization", "Bearer expired.or.garbage"))
				.andExpect(status().isOk());
		mvc.perform(get("/api/v1/public/emergency-guidance").header("Authorization", "Bearer " + token("x".repeat(65))))
				.andExpect(status().isOk());
	}

	@Test
	void aSuspendedAccount_stillGetsTheEmergencyPage() throws Exception {
		String admin = newSubject();
		grant(admin, tz.healthcare.shared.security.Role.PLATFORM_ADMIN);
		String user = newSubject();
		java.util.UUID id = userId(user);
		mvc.perform(as(post("/api/v1/admin/users/" + id + "/suspension"), admin)).andExpect(status().isOk());
		mvc.perform(as(get("/api/v1/public/emergency-guidance"), user)).andExpect(status().isOk());
	}

	@Test
	void onlyReading_isPublic() throws Exception {
		mvc.perform(post("/api/v1/public/emergency-guidance")).andExpect(status().isUnauthorized());
	}

	@Test
	void everyOtherRoute_stillNeedsSignIn() throws Exception {
		mvc.perform(get("/api/v1/public/anything-else")).andExpect(status().isUnauthorized());
		mvc.perform(get("/api/v1/patients/me")).andExpect(status().isUnauthorized());
		mvc.perform(get("/v3/api-docs")).andExpect(status().isUnauthorized());
		mvc.perform(get("/actuator/env")).andExpect(status().isUnauthorized());
	}
}
