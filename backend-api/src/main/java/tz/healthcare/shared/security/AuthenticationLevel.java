package tz.healthcare.shared.security;

import org.springframework.security.oauth2.jwt.Jwt;

/**
 * How strongly the user signed in, read from the token's {@code acr} claim. Keycloak puts {@code 1} for a password
 * and {@code 2} once a one-time code was also checked. Only plain digits count. A missing, empty, negative,
 * non-numeric or oversized value is level 0, so a malformed claim can never raise the level (deny by default).
 */
public final class AuthenticationLevel {

	/** The level that means a second factor was used. Staff roles need at least this. */
	public static final int MULTI_FACTOR = 2;

	private AuthenticationLevel() {
	}

	public static int of(Jwt jwt) {
		Object claim = jwt.getClaim("acr");
		if (!(claim instanceof String text) || text.length() != 1 || text.charAt(0) < '0' || text.charAt(0) > '9') {
			return 0;
		}
		return text.charAt(0) - '0';
	}
}
