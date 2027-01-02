package tz.healthcare.modules.telehealth.infrastructure.integration;

import java.net.URI;
import java.util.Set;

import org.springframework.boot.context.properties.ConfigurationProperties;

/**
 * Whether video visits are on, and the Agora credentials (ADR-007). Secrets come from the environment only. Start-up
 * fails, rather than running half configured, when the feature is on and something needed is missing.
 */
@ConfigurationProperties("afya.telehealth")
public record AgoraProperties(boolean enabled, boolean allowWithoutEjection, Agora agora) {

	public record Agora(String appId, String appCertificate, String customerId, String customerSecret,
			URI apiBaseUrl) {

		/** A record prints every field by default: these must never reach a log. */
		@Override
		public String toString() {
			return "Agora[redacted]";
		}
	}

	private static final String KEY = "^[0-9a-fA-F]{32}$";
	private static final Set<String> LOOPBACK = Set.of("localhost", "127.0.0.1", "[::1]");

	public AgoraProperties {
		agora = agora == null ? new Agora(null, null, null, null, null) : agora;
		if (enabled) {
			// The messages name variables, never values.
			if (!matches(agora.appId()) || !matches(agora.appCertificate())) {
				throw new IllegalStateException(
						"Video visits are on: AGORA_APP_ID and AGORA_APP_CERTIFICATE must each be 32 hexadecimal characters");
			}
			if (!allowWithoutEjection && (blank(agora.customerId()) || blank(agora.customerSecret()))) {
				throw new IllegalStateException(
						"Video visits are on: AGORA_CUSTOMER_ID and AGORA_CUSTOMER_SECRET are needed to remove participants");
			}
			requireSafe(agora.apiBaseUrl());
		}
	}

	boolean canEject() {
		return !blank(agora.customerId()) && !blank(agora.customerSecret());
	}

	/** Credentials are sent here, so it is https, except a loopback address used by tests. */
	static void requireSafe(URI base) {
		boolean ok = base != null && base.getHost() != null && base.getUserInfo() == null
				&& ("https".equals(base.getScheme())
						|| ("http".equals(base.getScheme()) && LOOPBACK.contains(base.getHost())));
		if (!ok) {
			throw new IllegalStateException("afya.telehealth.agora.api-base-url must be an https address");
		}
	}

	private static boolean matches(String value) {
		return value != null && value.matches(KEY);
	}

	private static boolean blank(String value) {
		return value == null || value.isBlank();
	}
}
