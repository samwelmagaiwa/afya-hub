package tz.healthcare.modules.identity.otp;

import static org.assertj.core.api.Assertions.assertThat;

import org.junit.jupiter.api.Test;
import org.springframework.test.context.TestPropertySource;

/** The platform-wide daily cap stops sending whatever the number, device or source (O3). */
@TestPropertySource(properties = "afya.auth.otp.daily-cap=3")
class OtpDailyCapIT extends OtpTestBase {

	@Test
	void afterTheCapNoCodeIsSent() throws Exception {
		jdbc.update("delete from identity.otp_challenges");
		for (int i = 0; i < 3; i++) {
			assertThat(ask(phone()).getResponse().getStatus()).isEqualTo(201);
		}
		assertThat(ask(phone()).getResponse().getStatus()).isEqualTo(429);
		assertThat(jdbc.queryForObject("select count(*) from audit.audit_events where action = 'OTP_REQUEST_REFUSED' and details::text like '%dailyCap%'",
				Long.class)).isGreaterThanOrEqualTo(1);
	}
}
