package tz.healthcare.shared.security;

import org.springframework.security.authentication.AbstractAuthenticationToken;
import org.springframework.security.core.authority.SimpleGrantedAuthority;
import org.springframework.security.oauth2.jwt.Jwt;

/** Authentication for a validated token whose authorities come from the platform database. */
public final class ActorAuthenticationToken extends AbstractAuthenticationToken {

	private static final long serialVersionUID = 1L;

	private final transient Actor actor;
	private final transient Jwt jwt;

	public ActorAuthenticationToken(Actor actor, Jwt jwt) {
		super(actor.roles().stream().map(r -> new SimpleGrantedAuthority("ROLE_" + r.name())).toList());
		this.actor = actor;
		this.jwt = jwt;
		setAuthenticated(true);
	}

	public Actor actor() {
		return actor;
	}

	@Override
	public Object getCredentials() {
		return jwt;
	}

	@Override
	public Object getPrincipal() {
		return actor;
	}

	@Override
	public String getName() {
		return actor.subject();
	}
}
