package tz.healthcare.modules.identity.domain.model;

import java.util.Set;
import java.util.UUID;

import tz.healthcare.modules.identity.domain.enums.UserStatus;
import tz.healthcare.shared.security.Role;

/** The platform account linked to a Keycloak subject. Holds no credentials and no contact details. */
public record UserAccount(UUID id, String subject, UserStatus status, Set<Role> roles) {

	public UserAccount {
		roles = Set.copyOf(roles);
	}

	public boolean isActive() {
		return status == UserStatus.ACTIVE;
	}
}
