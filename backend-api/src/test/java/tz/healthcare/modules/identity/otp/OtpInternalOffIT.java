package tz.healthcare.modules.identity.otp;

import static org.assertj.core.api.Assertions.assertThat;

import java.util.UUID;

import org.junit.jupiter.api.Test;
import org.springframework.test.context.TestPropertySource;

/** With no internal key configured the verify route does not exist (O6). */
@TestPropertySource(properties = "afya.auth.otp.internal-key=")
class OtpInternalOffIT extends OtpTestBase {

	@Test
	void theRouteAnswersNotFoundWhateverIsSent() throws Exception {
		UUID id = askOk(phone());
		for (String key : new String[] { null, internalKey, "" }) {
			assertThat(verify(key, id, "123456").getResponse().getStatus()).isEqualTo(404);
		}
	}
}
