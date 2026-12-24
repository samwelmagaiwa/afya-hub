package tz.healthcare.modules.payment;

import static org.assertj.core.api.Assertions.assertThat;
import static org.springframework.test.web.servlet.request.MockMvcRequestBuilders.get;
import static org.springframework.test.web.servlet.request.MockMvcRequestBuilders.post;

import java.util.UUID;

import org.junit.jupiter.api.Test;

import tz.healthcare.SharedTestState;
import tz.healthcare.modules.appointment.AppointmentTestBase;
import tz.healthcare.shared.security.Role;

/** Rate limits on the staff payment routes, with the limiter switched on (threat model B11). */
class PaymentOpsLimitsIT extends AppointmentTestBase {

	private String staff(Role role) throws Exception {
		String sub = newSubject();
		grant(sub, role);
		return sub;
	}

	@Test
	void staffWritesAreLimitedPerUser() throws Exception {
		String support = staff(Role.SUPPORT_AGENT);
		int limited = 0;
		SharedTestState.awaitRoomInRateLimitWindow();
		for (int i = 0; i < 40; i++) {
			var response = mvc.perform(json(as(post("/api/v1/admin/payments/" + UUID.randomUUID() + "/refunds"), support),
					"{\"amount\":1000,\"reason\":\"GOODWILL\",\"note\":\"Limit check\"}").header("Idempotency-Key", key())).andReturn().getResponse();
			if (response.getStatus() == 429) {
				limited++;
				assertThat(response.getHeader("Retry-After")).isNotBlank();
			}
		}
		assertThat(limited).isBetween(3, 17); // 30 a minute
		var other = mvc.perform(json(as(post("/api/v1/admin/payments/" + UUID.randomUUID() + "/refunds"), staff(Role.SUPPORT_AGENT)),
				"{\"amount\":1000,\"reason\":\"GOODWILL\",\"note\":\"Limit check\"}").header("Idempotency-Key", key())).andReturn().getResponse();
		assertThat(other.getStatus()).isNotEqualTo(429);
	}

	@Test
	void staffReadsAreLimitedPerUser() throws Exception {
		String support = staff(Role.SUPPORT_AGENT);
		int limited = 0;
		SharedTestState.awaitRoomInRateLimitWindow();
		for (int i = 0; i < 75; i++) {
			if (mvc.perform(as(get("/api/v1/admin/payments?limit=1"), support)).andReturn().getResponse().getStatus() == 429) {
				limited++;
			}
		}
		assertThat(limited).isBetween(5, 25);
	}
}
