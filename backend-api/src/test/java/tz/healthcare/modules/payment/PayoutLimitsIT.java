package tz.healthcare.modules.payment;

import static org.assertj.core.api.Assertions.assertThat;
import static org.springframework.test.web.servlet.request.MockMvcRequestBuilders.get;
import static org.springframework.test.web.servlet.request.MockMvcRequestBuilders.post;
import static org.springframework.test.web.servlet.request.MockMvcRequestBuilders.put;

import java.util.UUID;

import org.junit.jupiter.api.Test;

import tz.healthcare.SharedTestState;
import tz.healthcare.modules.appointment.AppointmentTestBase;
import tz.healthcare.shared.security.Role;

/** Rate limits on the payout routes, with the limiter switched on (threat model C11, Q14). */
class PayoutLimitsIT extends AppointmentTestBase {

	private String staff(Role role) throws Exception {
		String sub = newSubject();
		grant(sub, role);
		return sub;
	}

	@Test
	void aProfessionalsWritesAreLimited() throws Exception {
		Clinic c = clinic();
		int limited = 0;
		SharedTestState.awaitRoomInRateLimitWindow();
		for (int i = 0; i < 20; i++) {
			var response = mvc.perform(as(post("/api/v1/payouts/" + UUID.randomUUID() + "/cancel"), c.nurse())).andReturn().getResponse();
			if (response.getStatus() == 429) {
				limited++;
				assertThat(response.getHeader("Retry-After")).isNotBlank();
			}
		}
		assertThat(limited).isBetween(5, 15); // 10 a minute
		// Setting a destination counts in the same bucket, and another professional has their own.
		assertThat(mvc.perform(json(as(put("/api/v1/payouts/account"), c.nurse()), "{\"phoneNumber\":\"0712345678\"}")).andReturn().getResponse()
				.getStatus()).isEqualTo(429);
		assertThat(mvc.perform(as(post("/api/v1/payouts/" + UUID.randomUUID() + "/cancel"), clinic().nurse())).andReturn().getResponse().getStatus())
				.isNotEqualTo(429);
	}

	@Test
	void readsAreLimitedPerUser() throws Exception {
		Clinic c = clinic();
		int limited = 0;
		SharedTestState.awaitRoomInRateLimitWindow();
		for (int i = 0; i < 75; i++) {
			if (mvc.perform(as(get("/api/v1/payouts/balance"), c.nurse())).andReturn().getResponse().getStatus() == 429) {
				limited++;
			}
		}
		assertThat(limited).isBetween(5, 25);
	}

	@Test
	void staffRoutesAreLimitedPerUser() throws Exception {
		String support = staff(Role.SUPPORT_AGENT);
		int limited = 0;
		SharedTestState.awaitRoomInRateLimitWindow();
		for (int i = 0; i < 40; i++) {
			if (mvc.perform(json(as(post("/api/v1/admin/payouts/" + UUID.randomUUID() + "/review"), support), "{\"decision\":\"RECOMMEND\"}")).andReturn()
					.getResponse().getStatus() == 429) {
				limited++;
			}
		}
		assertThat(limited).isBetween(3, 17);
		int readLimited = 0;
		String other = staff(Role.SUPPORT_AGENT);
		SharedTestState.awaitRoomInRateLimitWindow();
		for (int i = 0; i < 75; i++) {
			if (mvc.perform(as(get("/api/v1/admin/payouts?limit=1"), other)).andReturn().getResponse().getStatus() == 429) {
				readLimited++;
			}
		}
		assertThat(readLimited).isBetween(5, 25);
	}
}
