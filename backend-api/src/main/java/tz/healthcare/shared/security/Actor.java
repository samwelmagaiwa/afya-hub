package tz.healthcare.shared.security;

import java.util.Set;
import java.util.UUID;

/**
 * The authenticated caller as the platform knows them: the internal user id, the Keycloak subject and the
 * roles held in the platform database at the time of the request. Never built from client input.
 */
public record Actor(UUID userId, String subject, Set<Role> roles) {

	public Actor {
		roles = Set.copyOf(roles);
	}

	public boolean hasRole(Role role) {
		return roles.contains(role);
	}
}
