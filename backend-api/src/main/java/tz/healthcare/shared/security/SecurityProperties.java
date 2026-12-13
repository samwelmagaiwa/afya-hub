package tz.healthcare.shared.security;

import java.time.Duration;
import java.util.List;

import org.springframework.boot.context.properties.ConfigurationProperties;

/**
 * Security settings bound from {@code afya.security.*}.
 *
 * @param cors cross-origin settings
 * @param jwt access-token rules beyond signature, issuer and audience
 */
@ConfigurationProperties(prefix = "afya.security")
public record SecurityProperties(Cors cors, Jwt jwt, Mfa mfa) {

	public SecurityProperties {
		cors = cors == null ? new Cors(List.of()) : cors;
		jwt = jwt == null ? new Jwt(null) : jwt;
		mfa = mfa == null ? new Mfa(null) : mfa;
	}

	/**
	 * @param requiredLevel the {@code acr} level a token must reach before staff roles apply. Default and minimum 2
	 *            (a one-time code besides the password); a lower value is refused at startup so the control cannot
	 *            be configured away
	 */
	public record Mfa(Integer requiredLevel) {

		public Mfa {
			requiredLevel = requiredLevel == null ? AuthenticationLevel.MULTI_FACTOR : requiredLevel;
			if (requiredLevel < AuthenticationLevel.MULTI_FACTOR || requiredLevel > 9) {
				throw new IllegalArgumentException(
						"afya.security.mfa.required-level must be between 2 and 9: staff must use a second factor");
			}
		}
	}

	/**
	 * @param maxLifetime longest allowed distance between a token's issue time and expiry (default 15 minutes,
	 *            the upper end of the 5 to 15 minute range proposed in HCP-ARCH-003 section 31.3)
	 */
	public record Jwt(Duration maxLifetime) {

		public Jwt {
			maxLifetime = maxLifetime == null ? Duration.ofMinutes(15) : maxLifetime;
			if (maxLifetime.isNegative() || maxLifetime.isZero()) {
				throw new IllegalArgumentException("afya.security.jwt.max-lifetime must be positive");
			}
		}
	}

	/**
	 * @param allowedOrigins exact origins allowed to call the API from a browser; never a wildcard
	 */
	public record Cors(List<String> allowedOrigins) {

		public Cors {
			allowedOrigins = allowedOrigins == null ? List.of() : List.copyOf(allowedOrigins);
			if (allowedOrigins.stream().anyMatch(o -> o.contains("*"))) {
				throw new IllegalArgumentException("Wildcard CORS origins are not allowed");
			}
		}
	}
}
