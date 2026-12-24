package tz.healthcare.modules.appointment;

import static org.assertj.core.api.Assertions.assertThat;
import static org.springframework.test.web.servlet.request.MockMvcRequestBuilders.get;
import static org.springframework.test.web.servlet.request.MockMvcRequestBuilders.post;
import static org.springframework.test.web.servlet.result.MockMvcResultMatchers.header;
import static org.springframework.test.web.servlet.result.MockMvcResultMatchers.status;

import java.util.UUID;

import org.junit.jupiter.api.Test;

import tz.healthcare.SharedTestState;

/** The rate limits on booking and on slot searching (threat model S18; D14), with the limiter switched on. */
class AppointmentLimitsIT extends AppointmentTestBase {

	@Test
	void bookingAttempts_areLimitedPerUser_withRetryAfter() throws Exception {
		String patient = patient();
		int limited = 0;
		SharedTestState.awaitRoomInRateLimitWindow();
		for (int i = 0; i < 26; i++) {
			var response = mvc.perform(json(as(post("/api/v1/appointments"), patient),
					"{\"slotId\":\"" + UUID.randomUUID() + "\"}").header("Idempotency-Key", key())).andReturn().getResponse();
			if (response.getStatus() == 429) {
				limited++;
				assertThat(response.getHeader("Retry-After")).isNotBlank();
			}
		}
		assertThat(limited).isBetween(4, 8); // 20 a minute
		// another person is not affected
		mvc.perform(json(as(post("/api/v1/appointments"), patient()), "{\"slotId\":\"" + UUID.randomUUID() + "\"}")
				.header("Idempotency-Key", key())).andExpect(status().isNotFound());
	}

	@Test
	void slotSearching_sharesTheDiscoveryReadLimit() throws Exception {
		String patient = patient();
		int limited = 0;
		SharedTestState.awaitRoomInRateLimitWindow();
		for (int i = 0; i < 40; i++) {
			var response = mvc.perform(as(get("/api/v1/discovery/providers/" + UUID.randomUUID() + "/slots"), patient))
					.andReturn().getResponse();
			if (response.getStatus() == 429) {
				limited++;
			}
		}
		assertThat(limited).isBetween(5, 15);
		mvc.perform(as(get("/api/v1/discovery/providers/" + UUID.randomUUID() + "/slots"), patient())).andExpect(status().isNotFound());
		assertThat(header().string("X-Content-Type-Options", "nosniff")).isNotNull();
	}
}
