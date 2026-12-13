package tz.healthcare.modules.identity.domain.repository;

import java.util.Optional;
import java.util.UUID;

import tz.healthcare.modules.identity.domain.enums.UserStatus;
import tz.healthcare.modules.identity.domain.model.UserAccount;
import tz.healthcare.shared.security.Role;

/** Outbound port for accounts and role mapping. */
public interface UserRepository {

	Optional<UserAccount> findBySubject(String subject);

	Optional<UserAccount> findById(UUID id);

	/** Creates the account if the subject is new. Returns true only for the call that created it. */
	boolean createIfAbsent(UUID id, String subject);

	/** Returns true if the role was added, false if the user already had it. */
	boolean grantRole(UUID userId, Role role, UUID grantedBy);

	/** Returns true if the role was removed. */
	boolean revokeRole(UUID userId, Role role);

	void setStatus(UUID userId, UserStatus status);

	long countActiveHolders(Role role);

	/** Serializes role and status changes so "at least one administrator remains" holds under concurrency. */
	void lockPrivilegeChanges();
}
