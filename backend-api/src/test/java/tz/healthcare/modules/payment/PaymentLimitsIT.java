package tz.healthcare.modules.payment;

import static org.assertj.core.api.Assertions.assertThat;
import static org.springframework.test.web.servlet.request.MockMvcRequestBuilders.get;
import static org.springframework.test.web.servlet.request.MockMvcRequestBuilders.post;

import java.util.UUID;

import org.junit.jupiter.api.Test;

import tz.healthcare.SharedTestState;
import tz.healthcare.modules.appointment.AppointmentTestBase;

/** The rate limits on opening payments, reading them and receiving callbacks, with the limiter switched on (D12). */
class PaymentLimitsIT extends AppointmentTestBase {

	@Test
	void openingPayments_isLimitedPerUser() throws Exception {
		String patient = patient();
		int limited = 0;
		SharedTestState.awaitRoomInRateLimitWindow();
		for (int i = 0; i < 16; i++) {
			var response = mvc.perform(json(as(post("/api/v1/payments/intents"), patient), "{\"appointmentId\":\"" + UUID.randomUUID() + "\"}")
					.header("Idempotency-Key", key())).andReturn().getResponse();
			if (response.getStatus() == 429) {
				limited++;
				assertThat(response.getHeader("Retry-After")).isNotBlank();
			}
		}
		assertThat(limited).isBetween(3, 9); // 10 a minute
		var other = mvc.perform(json(as(post("/api/v1/payments/intents"), patient()), "{\"appointmentId\":\"" + UUID.randomUUID() + "\"}")
				.header("Idempotency-Key", key())).andReturn().getResponse();
		assertThat(other.getStatus()).isNotEqualTo(429);
	}

	@Test
	void readingPayments_isLimitedPerUser() throws Exception {
		String patient = patient();
		int limited = 0;
		SharedTestState.awaitRoomInRateLimitWindow();
		for (int i = 0; i < 75; i++) {
			if (mvc.perform(as(get("/api/v1/payments/" + UUID.randomUUID()), patient)).andReturn().getResponse().getStatus() == 429) {
				limited++;
			}
		}
		assertThat(limited).isBetween(5, 25);
	}

	@Test
	void callbacks_haveTheirOwnLimit() throws Exception {
		int limited = 0;
		SharedTestState.awaitRoomInRateLimitWindow();
		for (int i = 0; i < 135; i++) {
			if (mvc.perform(post("/api/v1/webhooks/payments/sandbox").contentType("application/json").content("{}")).andReturn().getResponse()
					.getStatus() == 429) {
				limited++;
			}
		}
		assertThat(limited).isBetween(5, 30);
	}
}
