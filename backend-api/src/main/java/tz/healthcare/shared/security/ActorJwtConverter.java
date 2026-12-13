package tz.healthcare.shared.security;

import java.util.regex.Pattern;

import org.springframework.core.convert.converter.Converter;
import org.springframework.security.authentication.BadCredentialsException;
import org.springframework.security.authentication.DisabledException;
import org.springframework.security.oauth2.jwt.Jwt;

import tz.healthcare.shared.security.ActorDirectory.AccountDisabledException;

/**
 * Runs after the token has been validated. Looks the subject up in the platform database and builds the
 * authentication with the roles held there. Roles inside the token are deliberately ignored (HCP-ARCH-003
 * figure 10: the backend builds the authorization context). Staff roles are dropped unless the token shows multi-factor
 * sign-in (see {@link AuthenticationLevel}).
 */
public final class ActorJwtConverter implements Converter<Jwt, ActorAuthenticationToken> {

	private static final Pattern SUBJECT = Pattern.compile("^[A-Za-z0-9._:@-]{1,64}$");

	private final ActorDirectory directory;

	private final int requiredLevel;

	public ActorJwtConverter(ActorDirectory directory, int requiredLevel) {
		this.directory = directory;
		this.requiredLevel = requiredLevel;
	}

	@Override
	public ActorAuthenticationToken convert(Jwt jwt) {
		String subject = jwt.getSubject();
		if (subject == null || !SUBJECT.matcher(subject).matches()) {
			throw new BadCredentialsException("Invalid subject");
		}
		try {
			Actor actor = directory.resolve(subject);
			// Staff roles count only for a token that proves a second factor. The person stays signed in as an
			// ordinary user, but every staff endpoint answers 403 (and the denial is audited). The decision is
			// made here, from the signed token, so it does not depend on the client asking for strong sign-in.
			if (!actor.roles().isEmpty() && AuthenticationLevel.of(jwt) < requiredLevel) {
				actor = actor.withoutRoles();
			}
			return new ActorAuthenticationToken(actor, jwt);
		}
		catch (AccountDisabledException ex) {
			throw new DisabledException("Account is not active");
		}
	}
}
