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
 * figure 10: the backend builds the authorization context).
 */
public final class ActorJwtConverter implements Converter<Jwt, ActorAuthenticationToken> {

	private static final Pattern SUBJECT = Pattern.compile("^[A-Za-z0-9._:@-]{1,64}$");

	private final ActorDirectory directory;

	public ActorJwtConverter(ActorDirectory directory) {
		this.directory = directory;
	}

	@Override
	public ActorAuthenticationToken convert(Jwt jwt) {
		String subject = jwt.getSubject();
		if (subject == null || !SUBJECT.matcher(subject).matches()) {
			throw new BadCredentialsException("Invalid subject");
		}
		try {
			return new ActorAuthenticationToken(directory.resolve(subject), jwt);
		}
		catch (AccountDisabledException ex) {
			throw new DisabledException("Account is not active");
		}
	}
}
