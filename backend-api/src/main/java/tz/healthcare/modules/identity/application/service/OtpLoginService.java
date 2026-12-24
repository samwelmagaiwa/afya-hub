package tz.healthcare.modules.identity.application.service;

import java.nio.charset.StandardCharsets;
import java.security.MessageDigest;
import java.security.SecureRandom;
import java.time.Duration;
import java.time.Instant;
import java.util.LinkedHashMap;
import java.util.Map;
import java.util.UUID;
import java.util.regex.Pattern;

import org.springframework.boot.context.properties.EnableConfigurationProperties;
import org.springframework.stereotype.Service;
import org.springframework.transaction.annotation.Transactional;

import tz.healthcare.modules.identity.application.dto.OtpDtos.ChallengeView;
import tz.healthcare.modules.identity.application.dto.OtpDtos.RequestResult;
import tz.healthcare.modules.identity.application.dto.OtpDtos.VerifyResult;
import tz.healthcare.modules.identity.application.dto.OtpDtos.VerifyStatus;
import tz.healthcare.modules.identity.application.port.SmsSender;
import tz.healthcare.modules.identity.domain.repository.OtpChallengeRepository;
import tz.healthcare.modules.identity.domain.repository.OtpChallengeRepository.Challenge;
import tz.healthcare.shared.audit.AuditEntry;
import tz.healthcare.shared.audit.AuditOutcome;
import tz.healthcare.shared.audit.AuditRecorder;
import tz.healthcare.shared.crypto.FieldCipher;
import tz.healthcare.shared.error.DomainExceptions.RuleViolation;

/**
 * Sign-in with a phone number and a one-time code (docs/security/OTP_LOGIN_THREAT_MODEL.md). It makes and checks codes and
 * keeps the limits; Keycloak issues the tokens after asking this service to check a code.
 *
 * <p>Refusals are returned, not thrown, so that the audit row written for them is committed with the transaction.
 * The code is stored only as a keyed hash of challenge id and code; the number is encrypted; the device and the source address
 * are kept only as keyed hashes.
 */
@Service
@EnableConfigurationProperties(OtpProperties.class)
public class OtpLoginService {

	private static final Pattern MOBILE = Pattern.compile("^[67][0-9]{8}$");
	private static final int REFUSED_RETRY_SECONDS = 900;
	private static final String CODE_CONTEXT = "OTP-CODE:";

	private final OtpChallengeRepository challenges;
	private final SmsSender sms;
	private final FieldCipher cipher;
	private final AuditRecorder audit;
	private final OtpProperties properties;
	private final SecureRandom random = new SecureRandom();

	OtpLoginService(OtpChallengeRepository challenges, SmsSender sms, FieldCipher cipher, AuditRecorder audit,
			OtpProperties properties) {
		this.challenges = challenges;
		this.sms = sms;
		this.cipher = cipher;
		this.audit = audit;
		this.properties = properties;
	}

	/** A Tanzanian mobile number as {@code +255XXXXXXXXX}, or a refusal. Accepts +255, 255, 0 or no prefix, with spaces or hyphens. */
	public static String normalise(String raw) {
		if (raw == null) {
			throw new RuleViolation("Enter a Tanzanian mobile number.");
		}
		String s = raw.replace(" ", "").replace("-", "");
		if (s.startsWith("+255")) {
			s = s.substring(4);
		}
		else if (s.startsWith("255")) {
			s = s.substring(3);
		}
		else if (s.startsWith("0")) {
			s = s.substring(1);
		}
		if (!MOBILE.matcher(s).matches()) {
			throw new RuleViolation("Enter a Tanzanian mobile number.");
		}
		return "+255" + s;
	}

	static String mask(String phone) {
		return phone.substring(1, 4) + "******" + phone.substring(phone.length() - 3);
	}

	@Transactional("identityTx")
	public RequestResult request(String rawPhone, String deviceId, String sourceAddress) {
		String phone = normalise(rawPhone);
		Instant now = Instant.now();
		String phoneIndex = cipher.blindIndex("OTP-PHONE:" + phone);
		String deviceIndex = cipher.blindIndex("OTP-DEVICE:" + deviceId);
		String sourceIndex = cipher.blindIndex("OTP-SOURCE:" + (sourceAddress == null ? "" : sourceAddress));
		challenges.lockNumber(phoneIndex);

		Instant hourAgo = now.minus(Duration.ofHours(1));
		Instant dayAgo = now.minus(Duration.ofDays(1));
		String refusal = null;
		int retry = REFUSED_RETRY_SECONDS;
		Instant last = challenges.latestCreatedForNumber(phoneIndex).orElse(null);
		if (challenges.wrongAttemptsForNumberSince(phoneIndex, hourAgo) >= properties.wrongPerNumberHour()) {
			refusal = "blocked";
		}
		else if (last != null && last.plusSeconds(properties.resendSeconds()).isAfter(now)) {
			refusal = "cooldown";
			retry = (int) Math.max(1, Duration.between(now, last.plusSeconds(properties.resendSeconds())).toSeconds());
		}
		else if (challenges.countForNumberSince(phoneIndex, hourAgo) >= properties.perNumberHour()) {
			refusal = "numberHour";
		}
		else if (challenges.countForNumberSince(phoneIndex, dayAgo) >= properties.perNumberDay()) {
			refusal = "numberDay";
		}
		else if (challenges.countForDeviceSince(deviceIndex, hourAgo) >= properties.perDeviceHour()) {
			refusal = "device";
		}
		else if (challenges.countForSourceSince(sourceIndex, hourAgo) >= properties.perSourceHour()) {
			refusal = "source";
		}
		else if (challenges.countAllSince(dayAgo) >= properties.dailyCap()) {
			refusal = "dailyCap";
		}
		if (refusal != null) {
			audit.record(AuditEntry.of("OTP_REQUEST_REFUSED", AuditOutcome.DENIED, null, "otp_challenge", null,
					details("reason", refusal, "phone", mask(phone))));
			return new RequestResult(null, retry);
		}

		UUID id = UUID.randomUUID();
		String code = String.format("%06d", random.nextInt(1_000_000));
		challenges.replaceActive(phoneIndex);
		challenges.insert(id, phoneIndex, cipher.encrypt(phone, "otp-phone"), deviceIndex, sourceIndex, codeHash(id, code), now,
				now.plus(Duration.ofMinutes(properties.validMinutes())));
		// The message is sent inside the transaction: if the sender fails, the challenge is rolled back with it.
		sms.send(phone, "Afya Hub: msimbo wako / your code is " + code + ". Dakika " + properties.validMinutes() + " / "
				+ properties.validMinutes() + " minutes. Usimpe mtu / Never share it.");
		audit.record(AuditEntry.of("OTP_CODE_SENT", AuditOutcome.SUCCESS, null, "otp_challenge", id.toString(),
				details("phone", mask(phone))));
		return new RequestResult(new ChallengeView(id, properties.validMinutes() * 60, properties.resendSeconds()), 0);
	}

	/**
	 * Checks a code for Keycloak. The presented key must equal the configured one. Every failure of the code itself looks the
	 * same to the caller; the reason goes to the audit trail only.
	 */
	@Transactional("identityTx")
	public VerifyResult verifyForKeycloak(String presentedKey, UUID challengeId, String code) {
		if (!properties.internalRouteOn()) {
			return new VerifyResult(VerifyStatus.NOT_ENABLED, null);
		}
		if (presentedKey == null || !MessageDigest.isEqual(presentedKey.getBytes(StandardCharsets.UTF_8),
				properties.internalKey().getBytes(StandardCharsets.UTF_8))) {
			audit.record(AuditEntry.of("OTP_INTERNAL_KEY_REFUSED", AuditOutcome.DENIED, null, "otp_challenge", null, Map.of()));
			return new VerifyResult(VerifyStatus.KEY_REFUSED, null);
		}
		Instant now = Instant.now();
		Challenge c = challenges.findForUpdate(challengeId).orElse(null);
		if (c == null) {
			audit.record(AuditEntry.of("OTP_VERIFY_FAILED", AuditOutcome.FAILURE, null, "otp_challenge", null,
					details("reason", "unknown")));
			return failed();
		}
		String id = c.id().toString();
		if (!"ACTIVE".equals(c.state()) || !c.expiresAt().isAfter(now)) {
			audit.record(AuditEntry.of("OTP_VERIFY_FAILED", AuditOutcome.FAILURE, null, "otp_challenge", id,
					details("reason", "ACTIVE".equals(c.state()) ? "expired" : c.state().toLowerCase())));
			return failed();
		}
		if (challenges.wrongAttemptsForNumberSince(c.phoneIndex(), now.minus(Duration.ofHours(1))) >= properties.wrongPerNumberHour()) {
			challenges.markLocked(c.id());
			audit.record(AuditEntry.of("OTP_VERIFY_FAILED", AuditOutcome.FAILURE, null, "otp_challenge", id,
					details("reason", "blocked")));
			return failed();
		}
		if (code != null && MessageDigest.isEqual(codeHash(c.id(), code).getBytes(StandardCharsets.UTF_8),
				c.codeHash().getBytes(StandardCharsets.UTF_8))) {
			challenges.markUsed(c.id(), now);
			String phone = cipher.decrypt(c.phoneEncrypted(), "otp-phone");
			audit.record(AuditEntry.of("OTP_VERIFIED", AuditOutcome.SUCCESS, null, "otp_challenge", id, details("phone", mask(phone))));
			return new VerifyResult(VerifyStatus.OK, phone);
		}
		boolean locked = challenges.recordWrongAttempt(c.id(), properties.attemptsPerChallenge());
		audit.record(AuditEntry.of(locked ? "OTP_CHALLENGE_LOCKED" : "OTP_VERIFY_FAILED", AuditOutcome.FAILURE, null,
				"otp_challenge", id, details("reason", "wrong")));
		return failed();
	}

	/** Removes challenges and sandbox messages older than a day. */
	@Transactional("identityTx")
	public int removeOld() {
		return challenges.deleteCreatedBefore(Instant.now().minus(Duration.ofDays(1)));
	}

	private static VerifyResult failed() {
		return new VerifyResult(VerifyStatus.FAILED, null);
	}

	private String codeHash(UUID challengeId, String code) {
		return cipher.blindIndex(CODE_CONTEXT + challengeId + ":" + code);
	}

	private static Map<String, String> details(String... pairs) {
		Map<String, String> out = new LinkedHashMap<>();
		for (int i = 0; i < pairs.length; i += 2) {
			out.put(pairs[i], pairs[i + 1]);
		}
		return out;
	}
}
