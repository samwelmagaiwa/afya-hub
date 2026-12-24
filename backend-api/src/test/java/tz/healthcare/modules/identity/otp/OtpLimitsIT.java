package tz.healthcare.modules.identity.otp;

import static org.assertj.core.api.Assertions.assertThat;

import org.junit.jupiter.api.Test;
import org.springframework.test.context.TestPropertySource;

import tz.healthcare.SharedTestState;

/** The route limit per source address, with the limiter on (T11). */
@TestPropertySource(properties = "afya.rate-limit.enabled=true")
class OtpLimitsIT extends OtpTestBase {

	@Test
	void askingForCodesIsLimitedPerSourceAddress() throws Exception {
		String source = source();
		int limited = 0;
		SharedTestState.awaitRoomInRateLimitWindow();
		for (int i = 0; i < 28; i++) {
			var r = mvc.perform(json(org.springframework.test.web.servlet.request.MockMvcRequestBuilders.post("/api/v1/auth/otp/challenges").with(q -> {
				q.setRemoteAddr(source);
				return q;
			}), "{\"phoneNumber\":\"" + phone() + "\",\"deviceId\":\"" + device() + "\"}")).andReturn().getResponse();
			if (r.getStatus() == 429) {
				limited++;
			}
		}
		assertThat(limited).isBetween(5, 12);
	}
}
