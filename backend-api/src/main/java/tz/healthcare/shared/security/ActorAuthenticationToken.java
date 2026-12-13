package tz.healthcare.shared.security;

import java.util.ArrayList;
import java.util.List;

import org.springframework.security.authentication.AbstractAuthenticationToken;
import org.springframework.security.core.GrantedAuthority;
import org.springframework.security.core.authority.SimpleGrantedAuthority;
import org.springframework.security.oauth2.jwt.Jwt;

/** Authentication for a validated token whose authorities come from the platform database. */
public final class ActorAuthenticationToken extends AbstractAuthenticationToken {

	private static final long serialVersionUID = 1L;

	private final transient Actor actor;
	private final transient Jwt jwt;

	public ActorAuthenticationToken(Actor actor, Jwt jwt) {
		super(authoritiesOf(actor));
		this.actor = actor;
		this.jwt = jwt;
		setAuthenticated(true);
	}

	/**
	 * The roles the caller holds for this request and the permissions those roles carry. Endpoints check a
	 * permission; the role authorities stay for the few checks that are about the role itself.
	 */
	private static List<GrantedAuthority> authoritiesOf(Actor actor) {
		List<GrantedAuthority> out = new ArrayList<>();
		for (Role role : actor.roles()) {
			out.add(new SimpleGrantedAuthority("ROLE_" + role.name()));
			for (Permission permission : AccessMatrix.ofPlatformRole(role)) {
				out.add(new SimpleGrantedAuthority(permission.name()));
			}
		}
		return out.stream().distinct().toList();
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
