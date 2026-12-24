package tz.healthcare.modules.identity.otp;

import static org.assertj.core.api.Assertions.assertThat;
import static org.springframework.test.web.servlet.request.MockMvcRequestBuilders.post;

import java.util.UUID;

import org.junit.jupiter.api.Test;
import org.springframework.test.web.servlet.MvcResult;

/** Asking for a sign-in code: what is accepted, what is refused, what is kept, the sending limits (threat model T3 to T6). */
class OtpChallengeIT extends OtpTestBase {

	@Test
	void aCodeIsSentAndOnlyItsHashIsKept() throws Exception {
		String phone = phone();
		MvcResult r = ask(phone);
		assertThat(r.getResponse().getStatus()).isEqualTo(201);
		String answer = r.getResponse().getContentAsString();
		String code = codeSentTo(phone);
		assertThat(code).matches("[0-9]{6}");
		assertThat(answer).contains("challengeId", "validForSeconds", "resendAfterSeconds").doesNotContain(code).doesNotContain(phone)
				.doesNotContain(phone.substring(4));
		UUID id = UUID.fromString(com.jayway.jsonpath.JsonPath.read(answer, "$.challengeId"));
		var row = jdbc.queryForMap("select * from identity.otp_challenges where id = ?", id);
		assertThat(row.toString()).doesNotContain(code).doesNotContain(phone).doesNotContain(phone.substring(4));
		assertThat(row.get("state")).isEqualTo("ACTIVE");
		assertThat(row.get("code_hash").toString()).hasSize(64);
	}

	@Test
	void nothingSecretIsInTheAuditTrail() throws Exception {
		String phone = phone();
		askOk(phone);
		String code = codeSentTo(phone);
		String audit = jdbc.queryForList("select details::text from audit.audit_events where action = 'OTP_CODE_SENT' order by seq desc limit 5",
				String.class).toString();
		assertThat(audit).doesNotContain(code).doesNotContain(phone).doesNotContain(phone.substring(4));
	}

	@Test
	void everyNumberFormatOfTheSameMobileIsTheSameNumber() throws Exception {
		String digits = phone().substring(4);
		String a = "+255" + digits, b = "255" + digits, c = "0" + digits;
		askOk(a);
		// The second request is inside the cooldown of the first because it is the same number.
		assertThat(ask(b).getResponse().getStatus()).isEqualTo(429);
		assertThat(ask(c).getResponse().getStatus()).isEqualTo(429);
	}

	@Test
	void badInputIsRefused() throws Exception {
		for (String bad : new String[] { "", "abc", "+255512345678", "+254712345678", "0512345678", "07123", "+2557123456789012345",
				"+255 7' OR 1=1 --", "<script>", "+255712345678\n+255712345679" }) {
			MvcResult r = ask(bad, device(), source());
			assertThat(r.getResponse().getStatus()).as(bad).isIn(400, 422);
			assertThat(r.getResponse().getContentAsString()).doesNotContain("Exception").doesNotContain("at tz.");
		}
		for (String device : new String[] { "short", "has space in it 123456", "x".repeat(65), "bad/chars/here/123456" }) {
			assertThat(ask(phone(), device, source()).getResponse().getStatus()).as(device).isEqualTo(400);
		}
		for (String body : new String[] { "{}", "[]", "null", "{\"phoneNumber\":5,\"deviceId\":\"abcdefghijklmnop1\"}",
				"{\"phoneNumber\":\"+255712345678\",\"deviceId\":\"abcdefghijklmnop1\",\"role\":\"platform_admin\"}", "not json" }) {
			assertThat(mvc.perform(json(post("/api/v1/auth/otp/challenges"), body)).andReturn().getResponse().getStatus()).as(body).isEqualTo(400);
		}
	}

	@Test
	void aNewCodeForTheSameNumberNeedsTheCooldownToPass() throws Exception {
		String phone = phone();
		askOk(phone);
		MvcResult again = ask(phone);
		assertThat(again.getResponse().getStatus()).isEqualTo(429);
		assertThat(again.getResponse().getHeader("Retry-After")).isNotBlank();
		assertThat(jdbc.queryForObject("select count(*) from identity.otp_challenges where phone_index = ?", Long.class,
				cipher.blindIndex("OTP-PHONE:" + phone))).isEqualTo(1);
	}

	@Test
	void aNumberGetsThreeCodesAnHourAndTenADay() throws Exception {
		String phone = phone();
		for (int i = 0; i < 3; i++) {
			askOk(phone);
			ageChallenges(phone, "2 minutes");
		}
		assertThat(ask(phone).getResponse().getStatus()).isEqualTo(429); // the hourly limit, not the cooldown
		ageChallenges(phone, "2 hours");
		for (int i = 0; i < 3; i++) {
			askOk(phone);
			ageChallenges(phone, "2 minutes");
		}
		ageChallenges(phone, "2 hours");
		for (int i = 0; i < 3; i++) {
			askOk(phone);
			ageChallenges(phone, "2 minutes");
		}
		ageChallenges(phone, "2 hours");
		askOk(phone); // 10th in the day
		ageChallenges(phone, "2 minutes");
		assertThat(ask(phone).getResponse().getStatus()).isEqualTo(429); // the daily limit
		ageChallenges(phone, "25 hours");
		askOk(phone);
	}

	@Test
	void aDeviceGetsFiveCodesAnHourWhoeverTheNumberIs() throws Exception {
		String device = device();
		String source = source();
		for (int i = 0; i < 5; i++) {
			assertThat(ask(phone(), device, source).getResponse().getStatus()).isEqualTo(201);
		}
		assertThat(ask(phone(), device, source).getResponse().getStatus()).isEqualTo(429);
		assertThat(ask(phone(), device(), source).getResponse().getStatus()).isEqualTo(201); // another device, same source
	}

	@Test
	void aSourceAddressGetsTwentyCodesAnHourWhateverTheDevice() throws Exception {
		String source = source();
		for (int i = 0; i < 20; i++) {
			assertThat(ask(phone(), device(), source).getResponse().getStatus()).isEqualTo(201);
		}
		assertThat(ask(phone(), device(), source).getResponse().getStatus()).isEqualTo(429);
		assertThat(ask(phone(), device(), source()).getResponse().getStatus()).isEqualTo(201);
	}

	@Test
	void everyRefusalIsAudited_withoutSayingWhichLimitToTheCaller() throws Exception {
		String phone = phone();
		askOk(phone);
		MvcResult refused = ask(phone);
		assertThat(refused.getResponse().getContentAsString()).doesNotContainIgnoringCase("cooldown").doesNotContainIgnoringCase("device")
				.doesNotContainIgnoringCase("source").doesNotContain(phone);
		assertThat(jdbc.queryForObject("select count(*) from audit.audit_events where action = 'OTP_REQUEST_REFUSED' and details::text like ?",
				Long.class, "%cooldown%")).isGreaterThanOrEqualTo(1);
	}

	@Test
	void parallelAsksForOneNumberCreateOnlyOneChallenge() throws Exception {
		String phone = phone();
		var pool = java.util.concurrent.Executors.newFixedThreadPool(6);
		try {
			var tasks = new java.util.ArrayList<java.util.concurrent.Future<Integer>>();
			for (int i = 0; i < 6; i++) {
				tasks.add(pool.submit(() -> ask(phone).getResponse().getStatus()));
			}
			int created = 0;
			for (var t : tasks) {
				if (t.get() == 201) {
					created++;
				}
			}
			assertThat(created).isEqualTo(1);
		}
		finally {
			pool.shutdownNow();
		}
	}
}
