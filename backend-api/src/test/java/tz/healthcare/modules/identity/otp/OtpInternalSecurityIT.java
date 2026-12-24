package tz.healthcare.modules.identity.otp;

import static org.assertj.core.api.Assertions.assertThat;

import java.util.UUID;

import org.junit.jupiter.api.Test;

/** The internal verify route needs the shared key (threat model T7). */
class OtpInternalSecurityIT extends OtpTestBase {

	@Test
	void noKeyOrAWrongKeyIsRefusedAndAuditedAndTheCodeStaysUsable() throws Exception {
		String phone = phone();
		UUID id = askOk(phone);
		String code = codeSentTo(phone);
		for (String key : new String[] { null, "", "wrong", internalKey + "x", internalKey.toUpperCase(), internalKey.substring(1) }) {
			var r = verify(key, id, code).getResponse();
			assertThat(r.getStatus()).as("key " + key).isEqualTo(401);
			assertThat(r.getContentAsString()).doesNotContain(phone);
		}
		assertThat(stateOf(id)).isEqualTo("ACTIVE");
		assertThat(jdbc.queryForObject("select count(*) from audit.audit_events where action = 'OTP_INTERNAL_KEY_REFUSED'", Long.class))
				.isGreaterThanOrEqualTo(6);
		assertThat(verify(id, code).getResponse().getStatus()).isEqualTo(200);
	}

	@Test
	void aUserTokenDoesNotOpenTheInternalRoute() throws Exception {
		var r = mvc.perform(as(json(org.springframework.test.web.servlet.request.MockMvcRequestBuilders.post("/api/v1/internal/auth/otp/verify"),
				"{\"challengeId\":\"" + UUID.randomUUID() + "\",\"code\":\"123456\"}"), newSubject())).andReturn().getResponse();
		assertThat(r.getStatus()).isEqualTo(401);
	}
}
