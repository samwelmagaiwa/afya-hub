package tz.healthcare.modules.identity.otp;

import static org.assertj.core.api.Assertions.assertThat;

import org.junit.jupiter.api.Test;
import org.springframework.test.context.TestPropertySource;

/** With the sandbox sender off and no real sender, no code is made and nothing is stored (T12). */
@TestPropertySource(properties = "afya.auth.otp.sandbox-sms.enabled=false")
class OtpSandboxOffIT extends OtpTestBase {

	@Test
	void noSenderMeansNoCode() throws Exception {
		String phone = phone();
		var r = ask(phone).getResponse();
		assertThat(r.getStatus()).isEqualTo(503);
		assertThat(r.getContentAsString()).doesNotContain(phone);
		assertThat(jdbc.queryForObject("select count(*) from identity.otp_challenges where phone_index = ?", Long.class,
				cipher.blindIndex("OTP-PHONE:" + phone))).isZero();
	}
}
