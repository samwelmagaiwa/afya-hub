package tz.healthcare.modules.identity.otp;

import static org.assertj.core.api.Assertions.assertThat;

import java.util.UUID;

import org.junit.jupiter.api.Test;

/** Checking a code through the internal route: single use, expiry, guessing limits, one answer for every failure (T1, T2, T4). */
class OtpVerifyIT extends OtpTestBase {

	@Test
	void aRightCodeGivesTheNumberOnce() throws Exception {
		String phone = phone();
		UUID id = askOk(phone);
		String code = codeSentTo(phone);
		var ok = verify(id, code).getResponse();
		assertThat(ok.getStatus()).isEqualTo(200);
		assertThat(ok.getContentAsString()).contains(phone);
		assertThat(stateOf(id)).isEqualTo("USED");
		assertThat(verify(id, code).getResponse().getStatus()).isEqualTo(401); // aCodeWorksOnce
	}

	@Test
	void fiveWrongCodesKillTheChallengeEvenForTheRightCode() throws Exception {
		String phone = phone();
		UUID id = askOk(phone);
		String code = codeSentTo(phone);
		for (int i = 0; i < 5; i++) {
			assertThat(verify(id, wrongCode(code)).getResponse().getStatus()).isEqualTo(401);
		}
		assertThat(stateOf(id)).isEqualTo("LOCKED");
		assertThat(verify(id, code).getResponse().getStatus()).isEqualTo(401);
	}

	@Test
	void tenWrongCodesBlockTheNumberForAnHour() throws Exception {
		String phone = phone();
		String index = cipher.blindIndex("OTP-PHONE:" + phone);
		UUID last = null;
		for (int round = 0; round < 2; round++) {
			last = askOk(phone);
			for (int i = 0; i < 5; i++) {
				verify(last, wrongCode(codeSentTo(phone)));
			}
			// Let the one-minute wait pass without letting the wrong guesses leave the hour.
			jdbc.update("update identity.otp_challenges set created_at = created_at - interval '2 minutes' where phone_index = ?", index);
		}
		assertThat(ask(phone).getResponse().getStatus()).isEqualTo(429); // cannot get a new code
		// A fresh, still-valid challenge for the number cannot be checked either: the right code is refused.
		jdbc.update("update identity.otp_challenges set state = 'ACTIVE', expires_at = now() + interval '5 minutes' where id = ?", last);
		assertThat(verify(last, codeSentTo(phone)).getResponse().getStatus()).isEqualTo(401);
		ageChallenges(phone, "2 hours");
		askOk(phone); // an hour later the number works again
	}

	@Test
	void anExpiredCodeFails() throws Exception {
		String phone = phone();
		UUID id = askOk(phone);
		String code = codeSentTo(phone);
		ageChallenges(phone, "10 minutes");
		assertThat(verify(id, code).getResponse().getStatus()).isEqualTo(401);
	}

	@Test
	void aNewCodeKillsTheOldOne() throws Exception {
		String phone = phone();
		UUID first = askOk(phone);
		String oldCode = codeSentTo(phone);
		ageChallenges(phone, "2 minutes");
		UUID second = askOk(phone);
		assertThat(stateOf(first)).isEqualTo("REPLACED");
		assertThat(verify(first, oldCode).getResponse().getStatus()).isEqualTo(401);
		assertThat(verify(second, codeSentTo(phone)).getResponse().getStatus()).isEqualTo(200);
	}

	@Test
	void aCodeOnlyWorksForItsOwnChallenge() throws Exception {
		String a = phone(), b = phone();
		UUID idA = askOk(a);
		UUID idB = askOk(b);
		String codeA = codeSentTo(a);
		if (!codeA.equals(codeSentTo(b))) {
			assertThat(verify(idB, codeA).getResponse().getStatus()).isEqualTo(401);
		}
		assertThat(verify(idA, codeA).getResponse().getStatus()).isEqualTo(200);
	}

	@Test
	void everyFailureLooksTheSame() throws Exception {
		String phone = phone();
		UUID id = askOk(phone);
		String code = codeSentTo(phone);
		var wrong = verify(id, wrongCode(code)).getResponse();
		var unknown = verify(UUID.randomUUID(), code).getResponse();
		verify(id, code); // used now
		var used = verify(id, code).getResponse();
		for (var r : new org.springframework.mock.web.MockHttpServletResponse[] { wrong, unknown, used }) {
			assertThat(r.getStatus()).isEqualTo(401);
			assertThat(r.getContentAsString()).isEmpty();
		}
	}

	@Test
	void parallelGuessesCannotBothPass() throws Exception {
		String phone = phone();
		UUID id = askOk(phone);
		String code = codeSentTo(phone);
		var pool = java.util.concurrent.Executors.newFixedThreadPool(6);
		try {
			var tasks = new java.util.ArrayList<java.util.concurrent.Future<Integer>>();
			for (int i = 0; i < 6; i++) {
				tasks.add(pool.submit(() -> verify(id, code).getResponse().getStatus()));
			}
			int passed = 0;
			for (var t : tasks) {
				if (t.get() == 200) {
					passed++;
				}
			}
			assertThat(passed).isEqualTo(1);
		}
		finally {
			pool.shutdownNow();
		}
	}

	@Test
	void malformedCodesAreRefusedBeforeTheyAreChecked() throws Exception {
		UUID id = askOk(phone());
		for (String bad : new String[] { "12345", "1234567", "abcdef", "12 456", "" }) {
			assertThat(verify(id, bad).getResponse().getStatus()).as(bad).isEqualTo(400);
		}
	}

	@Test
	void successAndFailureAreAudited_withoutCodeOrNumber() throws Exception {
		String phone = phone();
		UUID id = askOk(phone);
		String code = codeSentTo(phone);
		verify(id, wrongCode(code));
		verify(id, code);
		String audit = jdbc.queryForList("select details::text from audit.audit_events where resource_id = ?", String.class, id.toString()).toString();
		assertThat(jdbc.queryForObject("select count(*) from audit.audit_events where resource_id = ? and action = 'OTP_VERIFIED'", Long.class,
				id.toString())).isEqualTo(1);
		assertThat(jdbc.queryForObject("select count(*) from audit.audit_events where resource_id = ? and action = 'OTP_VERIFY_FAILED'", Long.class,
				id.toString())).isEqualTo(1);
		assertThat(audit).doesNotContain(code).doesNotContain(phone).doesNotContain(phone.substring(4));
	}
}
