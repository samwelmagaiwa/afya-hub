package tz.healthcare.modules.encounter;

import static org.assertj.core.api.Assertions.assertThat;
import static org.springframework.test.web.servlet.request.MockMvcRequestBuilders.get;
import static org.springframework.test.web.servlet.result.MockMvcResultMatchers.status;

import java.util.UUID;

import org.junit.jupiter.api.Test;

import tz.healthcare.SharedTestState;

/** The lower read limit on clinical history, with the limiter switched on (threat model E16, D10). */
class EncounterLimitsIT extends EncounterTestBase {

	@Test
	void readingClinicalHistory_isLimitedPerUser_withRetryAfter() throws Exception {
		String patient = patient();
		int limited = 0;
		SharedTestState.awaitRoomInRateLimitWindow();
		for (int i = 0; i < 70; i++) {
			var response = mvc.perform(as(get("/api/v1/encounters/" + UUID.randomUUID() + "/records"), patient)).andReturn()
					.getResponse();
			if (response.getStatus() == 429) {
				limited++;
				assertThat(response.getHeader("Retry-After")).isNotBlank();
			}
		}
		assertThat(limited).isBetween(5, 15); // 60 a minute
		mvc.perform(as(get("/api/v1/encounters/" + UUID.randomUUID() + "/records"), patient())).andExpect(status().isNotFound());
	}

	@Test
	void theListsShareTheirOwnLimit() throws Exception {
		String patient = patient();
		int limited = 0;
		SharedTestState.awaitRoomInRateLimitWindow();
		for (int i = 0; i < 70; i++) {
			if (mvc.perform(as(get("/api/v1/patients/me/encounters"), patient)).andReturn().getResponse().getStatus() == 429) {
				limited++;
			}
		}
		assertThat(limited).isBetween(5, 15);
	}
}
