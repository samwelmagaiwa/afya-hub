package tz.healthcare.modules.nursing;

import static org.assertj.core.api.Assertions.assertThat;
import static org.springframework.test.web.servlet.request.MockMvcRequestBuilders.get;
import static org.springframework.test.web.servlet.request.MockMvcRequestBuilders.post;
import static org.springframework.test.web.servlet.result.MockMvcResultMatchers.status;

import org.junit.jupiter.api.Test;

import tz.healthcare.SharedTestState;

/** The catalogue is limited per user, with the limiter switched on (threat model D10). */
class NursingLimitsIT extends NursingTestBase {

	@Test
	void readingTheCatalogue_isLimitedPerUser_withRetryAfter() throws Exception {
		String patient = patient();
		int limited = 0;
		SharedTestState.awaitRoomInRateLimitWindow();
		for (int i = 0; i < 70; i++) {
			var response = mvc.perform(as(get("/api/v1/nursing/procedures"), patient)).andReturn().getResponse();
			if (response.getStatus() == 429) {
				limited++;
				assertThat(response.getHeader("Retry-After")).isNotBlank();
			}
		}
		assertThat(limited).isBetween(5, 15); // 60 a minute
		published(patient(), "NO_SUCH_CODE").andExpect(status().isNotFound());
	}

	@Test
	void writingTheCatalogue_isLimitedPerUser() throws Exception {
		String reviewer = reviewer();
		int limited = 0;
		SharedTestState.awaitRoomInRateLimitWindow();
		for (int i = 0; i < 40; i++) {
			if (mvc.perform(json(as(post(ADMIN), reviewer), "{}")).andReturn().getResponse().getStatus() == 429) {
				limited++;
			}
		}
		assertThat(limited).isBetween(5, 15); // 30 a minute
	}
}
