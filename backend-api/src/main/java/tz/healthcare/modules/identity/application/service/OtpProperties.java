package tz.healthcare.modules.identity.application.service;

import org.springframework.boot.context.properties.ConfigurationProperties;
import org.springframework.boot.context.properties.bind.DefaultValue;

/**
 * Limits and switches for phone sign-in (docs/security/OTP_LOGIN_THREAT_MODEL.md O1 to O6). The internal key is the secret
 * that only Keycloak knows; without it (or with one shorter than 32 characters) the verify route does not exist.
 */
@ConfigurationProperties(prefix = "afya.auth.otp")
public record OtpProperties(@DefaultValue("5") int validMinutes, @DefaultValue("60") int resendSeconds,
		@DefaultValue("3") int perNumberHour, @DefaultValue("10") int perNumberDay, @DefaultValue("5") int perDeviceHour,
		@DefaultValue("20") int perSourceHour, @DefaultValue("5000") int dailyCap,
		@DefaultValue("5") int attemptsPerChallenge, @DefaultValue("10") int wrongPerNumberHour,
		@DefaultValue("") String internalKey, @DefaultValue SandboxSms sandboxSms) {

	public OtpProperties {
		if (validMinutes < 1 || validMinutes > 15 || resendSeconds < 10 || perNumberHour < 1 || perNumberDay < perNumberHour
				|| perDeviceHour < 1 || perSourceHour < 1 || dailyCap < 1 || attemptsPerChallenge < 1 || attemptsPerChallenge > 20
				|| wrongPerNumberHour < attemptsPerChallenge) {
			throw new IllegalStateException("afya.auth.otp has a limit outside its allowed range");
		}
		if (internalKey == null) {
			internalKey = "";
		}
		if (!internalKey.isEmpty() && internalKey.length() < 32) {
			throw new IllegalStateException("afya.auth.otp.internal-key must be at least 32 characters");
		}
	}

	public boolean internalRouteOn() {
		return !internalKey.isEmpty();
	}

	/** The development sender that writes messages to a table. Off unless asked for. */
	public record SandboxSms(@DefaultValue("false") boolean enabled) {
	}
}
