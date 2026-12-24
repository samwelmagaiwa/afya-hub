package tz.healthcare.modules.identity.otp;

import static org.springframework.test.web.servlet.request.MockMvcRequestBuilders.post;

import java.util.UUID;
import java.util.concurrent.ThreadLocalRandom;
import java.util.regex.Matcher;
import java.util.regex.Pattern;

import org.springframework.test.context.TestPropertySource;
import org.springframework.test.web.servlet.MvcResult;

import tz.healthcare.IntegrationTestBase;

/** Helpers for phone sign-in tests. Each call uses its own source address unless told otherwise, so the per-source limit never crosses tests. */
@TestPropertySource(properties = "afya.rate-limit.enabled=false")
abstract class OtpTestBase extends IntegrationTestBase {

	/** The key configured for the test profile, read from there so no key-shaped literal sits in the source. */
	@org.springframework.beans.factory.annotation.Value("${afya.auth.otp.internal-key}")
	String internalKey;
	private static final Pattern CODE = Pattern.compile("([0-9]{6})");

	static String phone() {
		return "+2557" + String.format("%08d", ThreadLocalRandom.current().nextInt(100_000_000));
	}

	static String device() {
		return "dev-" + UUID.randomUUID();
	}

	static String source() {
		ThreadLocalRandom r = ThreadLocalRandom.current();
		return "10." + r.nextInt(256) + "." + r.nextInt(256) + "." + (1 + r.nextInt(254));
	}

	MvcResult ask(String phone, String device, String source) throws Exception {
		return mvc.perform(json(post("/api/v1/auth/otp/challenges").with(r -> {
			r.setRemoteAddr(source);
			return r;
		}), "{\"phoneNumber\":\"" + phone + "\",\"deviceId\":\"" + device + "\"}")).andReturn();
	}

	MvcResult ask(String phone) throws Exception {
		return ask(phone, device(), source());
	}

	UUID askOk(String phone) throws Exception {
		MvcResult r = ask(phone);
		org.assertj.core.api.Assertions.assertThat(r.getResponse().getStatus()).isEqualTo(201);
		return UUID.fromString(com.jayway.jsonpath.JsonPath.read(r.getResponse().getContentAsString(), "$.challengeId"));
	}

	/** The code in the newest sandbox message for a number, found by its masked form. */
	String codeSentTo(String phone) {
		String mask = phone.substring(1, 4) + "******" + phone.substring(phone.length() - 3);
		String body = jdbc.queryForObject("select body from identity.sandbox_sms where phone_mask = ? order by id desc limit 1",
				String.class, mask);
		Matcher m = CODE.matcher(body);
		org.assertj.core.api.Assertions.assertThat(m.find()).isTrue();
		return m.group(1);
	}

	MvcResult verify(String key, UUID challenge, String code) throws Exception {
		var b = post("/api/v1/internal/auth/otp/verify");
		if (key != null) {
			b = b.header("X-Afya-Internal-Key", key);
		}
		return mvc.perform(json(b, "{\"challengeId\":\"" + challenge + "\",\"code\":\"" + code + "\"}")).andReturn();
	}

	MvcResult verify(UUID challenge, String code) throws Exception {
		return verify(internalKey, challenge, code);
	}

	String wrongCode(String right) {
		return right.equals("000000") ? "000001" : "000000";
	}

	@org.springframework.beans.factory.annotation.Autowired
	protected tz.healthcare.shared.crypto.FieldCipher cipher;

	/** Makes a number's stored challenges look older by an interval such as '2 hours', so cooldowns and counts no longer apply. */
	void ageChallenges(String phone, String interval) {
		jdbc.update("update identity.otp_challenges set created_at = created_at - ?::interval, expires_at = expires_at - ?::interval "
				+ "where phone_index = ?", interval, interval, cipher.blindIndex("OTP-PHONE:" + phone));
	}

	String stateOf(UUID challenge) {
		return jdbc.queryForObject("select state from identity.otp_challenges where id = ?", String.class, challenge);
	}
}
