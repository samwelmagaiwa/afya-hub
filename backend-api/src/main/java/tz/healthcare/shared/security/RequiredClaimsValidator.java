package tz.healthcare.shared.security;

import java.time.Clock;
import java.time.Duration;
import java.time.Instant;

import org.springframework.security.oauth2.core.OAuth2Error;
import org.springframework.security.oauth2.core.OAuth2TokenValidator;
import org.springframework.security.oauth2.core.OAuth2TokenValidatorResult;
import org.springframework.security.oauth2.jwt.Jwt;

/**
 * Rejects tokens that omit the claims every access token of this platform must carry, or that live longer
 * than the configured maximum. Signature, issuer, audience, expiry and not-before are checked by the
 * resource server's own validators; this adds the parts it does not require by default
 * (HCP-ARCH-003 section 31.3): an expiry, an issue time, a subject and a bounded lifetime.
 */
final class RequiredClaimsValidator implements OAuth2TokenValidator<Jwt> {

	private static final OAuth2Error INVALID = new OAuth2Error("invalid_token",
			"The token is missing a required claim or is valid for too long", null);

	/** Clock drift tolerated when judging how far in the future a token expires. */
	private static final Duration SKEW = Duration.ofMinutes(1);

	private final Duration maxLifetime;

	private final Clock clock;

	RequiredClaimsValidator(Duration maxLifetime) {
		this(maxLifetime, Clock.systemUTC());
	}

	RequiredClaimsValidator(Duration maxLifetime, Clock clock) {
		this.maxLifetime = maxLifetime;
		this.clock = clock;
	}

	@Override
	public OAuth2TokenValidatorResult validate(Jwt jwt) {
		Instant issuedAt = jwt.getIssuedAt();
		Instant expiresAt = jwt.getExpiresAt();
		String subject = jwt.getSubject();
		if (issuedAt == null || expiresAt == null || subject == null || subject.isBlank()) {
			return OAuth2TokenValidatorResult.failure(INVALID);
		}
		if (Duration.between(issuedAt, expiresAt).compareTo(maxLifetime) > 0) {
			return OAuth2TokenValidatorResult.failure(INVALID);
		}
		// The resource server fills in a missing issue time (as expiry minus one second), so the check above
		// alone could be sidestepped by omitting "iat". Bound the time left until expiry as well.
		if (expiresAt.isAfter(clock.instant().plus(maxLifetime).plus(SKEW))) {
			return OAuth2TokenValidatorResult.failure(INVALID);
		}
		return OAuth2TokenValidatorResult.success();
	}
}
