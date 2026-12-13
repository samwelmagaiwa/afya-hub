package tz.healthcare.modules.identity.application.service;

import java.util.EnumSet;
import java.util.List;
import java.util.Map;
import java.util.Set;
import java.util.UUID;

import org.springframework.stereotype.Service;
import org.springframework.transaction.annotation.Transactional;

import tz.healthcare.modules.identity.application.dto.UserView;
import tz.healthcare.modules.identity.domain.enums.UserStatus;
import tz.healthcare.modules.identity.domain.model.UserAccount;
import tz.healthcare.modules.identity.domain.repository.UserRepository;
import tz.healthcare.shared.audit.AuditEntry;
import tz.healthcare.shared.audit.AuditOutcome;
import tz.healthcare.shared.audit.AuditRecorder;
import tz.healthcare.shared.error.DomainExceptions.Forbidden;
import tz.healthcare.shared.error.DomainExceptions.NotFound;
import tz.healthcare.shared.error.DomainExceptions.RuleViolation;
import tz.healthcare.shared.security.AccessMatrix;
import tz.healthcare.shared.security.Actor;
import tz.healthcare.shared.security.ActorDirectory;
import tz.healthcare.shared.security.CurrentActor;
import tz.healthcare.shared.security.Permission;
import tz.healthcare.shared.security.Role;

/**
 * Accounts and privileges (HCP-ARCH-003 section 4). Every privilege change is serialized, re-checks that the
 * administrator still holds the role, and is audited before it commits.
 */
@Service
public class IdentityService implements ActorDirectory {

	private final UserRepository users;
	private final AuditRecorder audit;

	IdentityService(UserRepository users, AuditRecorder audit) {
		this.users = users;
		this.audit = audit;
	}

	/** Token subject to platform caller. A first-time subject gets an account with no roles. */
	@Override
	@Transactional("identityTx")
	public Actor resolve(String subject) {
		UserAccount account = users.findBySubject(subject).orElse(null);
		if (account == null) {
			UUID id = UUID.randomUUID();
			if (users.createIfAbsent(id, subject)) {
				audit.record(AuditEntry.success("USER_PROVISIONED", id, "user", id.toString()));
			}
			account = users.findBySubject(subject).orElseThrow();
		}
		if (!account.isActive()) {
			throw new AccountDisabledException();
		}
		return new Actor(account.id(), account.subject(), account.roles());
	}

	@Transactional(value = "identityTx", readOnly = true)
	public UserView me() {
		Actor actor = CurrentActor.require();
		UserAccount account = users.findById(actor.userId()).orElseThrow();
		// Report the roles that apply to this request, not every role held: a token without a second factor has
		// none of the staff roles, and a screen must not be offered for a call that will be refused.
		List<String> applied = actor.roles().stream().map(Role::name).sorted().toList();
		return new UserView(account.id(), account.status().name(), applied);
	}

	@Transactional(value = "identityTx", readOnly = true)
	public UserView findBySubject(String subject) {
		return view(users.findBySubject(subject).orElseThrow(() -> new NotFound("User not found.")));
	}

	@Transactional("identityTx")
	public UserView grantRole(UUID targetId, Role role) {
		UserAccount target = privilegedTarget(targetId, role);
		if (!target.isActive()) {
			throw new RuleViolation("The account is suspended.");
		}
		Actor actor = CurrentActor.require();
		if (users.grantRole(targetId, role, actor.userId())) {
			audit.record(AuditEntry.of("ROLE_GRANTED", AuditOutcome.SUCCESS, actor.userId(), "user",
					targetId.toString(), Map.of("role", role.name())));
		}
		return view(users.findById(targetId).orElseThrow());
	}

	@Transactional("identityTx")
	public UserView revokeRole(UUID targetId, Role role) {
		UserAccount target = privilegedTarget(targetId, role);
		Actor actor = CurrentActor.require();
		if (role == Role.SUPER_ADMIN && target.roles().contains(role) && users.countActiveHolders(role) <= 1) {
			throw new RuleViolation("The last super administrator cannot be removed.");
		}
		if (users.revokeRole(targetId, role)) {
			audit.record(AuditEntry.of("ROLE_REVOKED", AuditOutcome.SUCCESS, actor.userId(), "user",
					targetId.toString(), Map.of("role", role.name())));
		}
		return view(users.findById(targetId).orElseThrow());
	}

	@Transactional("identityTx")
	public UserView suspend(UUID targetId) {
		UserAccount target = privilegedTarget(targetId, null);
		Actor actor = CurrentActor.require();
		if (target.isActive()) {
			boolean isSuper = target.roles().contains(Role.SUPER_ADMIN);
			if (isSuper && users.countActiveHolders(Role.SUPER_ADMIN) <= 1) {
				throw new RuleViolation("The last super administrator cannot be suspended.");
			}
			users.setStatus(targetId, UserStatus.SUSPENDED);
			audit.record(AuditEntry.success("USER_SUSPENDED", actor.userId(), "user", targetId.toString()));
		}
		return view(users.findById(targetId).orElseThrow());
	}

	@Transactional("identityTx")
	public UserView reactivate(UUID targetId) {
		UserAccount target = privilegedTarget(targetId, null);
		Actor actor = CurrentActor.require();
		if (!target.isActive()) {
			users.setStatus(targetId, UserStatus.ACTIVE);
			audit.record(AuditEntry.success("USER_REACTIVATED", actor.userId(), "user", targetId.toString()));
		}
		return view(users.findById(targetId).orElseThrow());
	}

	/**
	 * First administrator, for a brand-new installation only: creates the account for the configured subject and
	 * grants the super administrator role if none exists. Does nothing otherwise.
	 *
	 * @return true if the role was granted
	 */
	@Transactional("identityTx")
	public boolean bootstrapAdministrator(String subject) {
		users.lockPrivilegeChanges();
		if (users.countActiveHolders(Role.SUPER_ADMIN) > 0) {
			return false;
		}
		UUID id = UUID.randomUUID();
		if (users.createIfAbsent(id, subject)) {
			audit.record(AuditEntry.success("USER_PROVISIONED", id, "user", id.toString()));
		}
		UserAccount account = users.findBySubject(subject).orElseThrow();
		users.setStatus(account.id(), UserStatus.ACTIVE);
		users.grantRole(account.id(), Role.SUPER_ADMIN, null);
		audit.record(AuditEntry.of("ROLE_GRANTED", AuditOutcome.SUCCESS, null, "user", account.id().toString(),
				Map.of("role", Role.SUPER_ADMIN.name(), "bootstrap", "true")));
		return true;
	}

	/**
	 * Common guard for administrator actions: takes the privilege lock, then re-reads the administrator's own roles
	 * (a concurrent change may have removed them since the request started) and refuses self-service changes.
	 *
	 * <p>Two tiers. Anyone who can manage accounts may handle the ordinary staff roles. Changing the admin tier
	 * (super administrator, platform administrator), or an account that holds an admin-tier role, needs the
	 * admin-tier permission, so one administrator cannot create or remove another. The roles counted are the ones
	 * held now <em>and</em> applied to this request, so a password-only sign-in has none of them.
	 *
	 * @param role the role being granted or removed, or null when the action is on the account itself
	 */
	private UserAccount privilegedTarget(UUID targetId, Role role) {
		users.lockPrivilegeChanges();
		Actor actor = CurrentActor.require();
		UserAccount self = users.findById(actor.userId()).orElseThrow(() -> new Forbidden("Access is denied."));
		Set<Permission> held = EnumSet.noneOf(Permission.class);
		if (self.isActive()) {
			self.roles().stream().filter(actor.roles()::contains)
					.forEach(r -> held.addAll(AccessMatrix.ofPlatformRole(r)));
		}
		if (!held.contains(Permission.USER_ACCOUNT_MANAGE)) {
			throw new Forbidden("Access is denied.");
		}
		if (actor.userId().equals(targetId)) {
			throw new Forbidden("Administrators cannot change their own roles or status.");
		}
		UserAccount target = users.findById(targetId).orElseThrow(() -> new NotFound("User not found."));
		boolean touchesAdminTier = (role != null && role.adminTier()) || target.roles().stream().anyMatch(Role::adminTier);
		if (touchesAdminTier && !held.contains(Permission.ADMIN_TIER_MANAGE)) {
			throw new Forbidden("Access is denied.");
		}
		return target;
	}

	private static UserView view(UserAccount account) {
		return new UserView(account.id(), account.status().name(),
				account.roles().stream().map(Role::name).sorted().toList());
	}
}
