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

	/** The same caller with no staff roles: used when the token does not prove a second factor. */
	public Actor withoutRoles() {
		return new Actor(userId, subject, Set.of());
	}

	/** True if one of the roles applied to this request carries the permission. */
	public boolean can(Permission permission) {
		return roles.stream().anyMatch(r -> AccessMatrix.ofPlatformRole(r).contains(permission));
	}

	public boolean hasRole(Role role) {
		return roles.contains(role);
	}
}
