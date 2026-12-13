package tz.healthcare.modules.identity.infrastructure.persistence.adapter;

import java.sql.Timestamp;
import java.time.Instant;
import java.util.EnumSet;
import java.util.Optional;
import java.util.Set;
import java.util.UUID;

import org.springframework.beans.factory.annotation.Qualifier;
import org.springframework.jdbc.core.simple.JdbcClient;
import org.springframework.stereotype.Repository;

import tz.healthcare.modules.identity.domain.enums.UserStatus;
import tz.healthcare.modules.identity.domain.model.UserAccount;
import tz.healthcare.modules.identity.domain.repository.UserRepository;
import tz.healthcare.shared.security.Role;

/** Accounts and roles on the identity module's own database role. All values are bound parameters. */
@Repository
class JdbcUserRepository implements UserRepository {

	private static final long PRIVILEGE_LOCK = 7_102_001L;

	private final JdbcClient jdbc;

	JdbcUserRepository(@Qualifier("identityJdbc") JdbcClient jdbc) {
		this.jdbc = jdbc;
	}

	@Override
	public Optional<UserAccount> findBySubject(String subject) {
		return jdbc.sql("SELECT id, keycloak_subject, status FROM identity.users WHERE keycloak_subject = :s")
				.param("s", subject).query((rs, n) -> account(rs.getObject("id", UUID.class),
						rs.getString("keycloak_subject"), rs.getString("status")))
				.optional();
	}

	@Override
	public Optional<UserAccount> findById(UUID id) {
		return jdbc.sql("SELECT id, keycloak_subject, status FROM identity.users WHERE id = :id").param("id", id)
				.query((rs, n) -> account(rs.getObject("id", UUID.class), rs.getString("keycloak_subject"),
						rs.getString("status")))
				.optional();
	}

	private UserAccount account(UUID id, String subject, String status) {
		Set<Role> roles = EnumSet.noneOf(Role.class);
		jdbc.sql("SELECT role_code FROM identity.user_roles WHERE user_id = :id").param("id", id)
				.query(String.class).list().forEach(code -> roles.add(Role.valueOf(code)));
		return new UserAccount(id, subject, UserStatus.valueOf(status), roles);
	}

	@Override
	public boolean createIfAbsent(UUID id, String subject) {
		return jdbc.sql("""
				INSERT INTO identity.users (id, keycloak_subject) VALUES (:id, :s)
				ON CONFLICT (keycloak_subject) DO NOTHING""").param("id", id).param("s", subject).update() == 1;
	}

	@Override
	public boolean grantRole(UUID userId, Role role, UUID grantedBy) {
		return jdbc.sql("""
				INSERT INTO identity.user_roles (user_id, role_code, granted_by) VALUES (:u, :r, :g)
				ON CONFLICT (user_id, role_code) DO NOTHING""").param("u", userId).param("r", role.name())
				.param("g", grantedBy).update() == 1;
	}

	@Override
	public boolean revokeRole(UUID userId, Role role) {
		return jdbc.sql("DELETE FROM identity.user_roles WHERE user_id = :u AND role_code = :r").param("u", userId)
				.param("r", role.name()).update() == 1;
	}

	@Override
	public void setStatus(UUID userId, UserStatus status) {
		jdbc.sql("""
				UPDATE identity.users SET status = :s, status_changed_at = :at, version = version + 1
				WHERE id = :id""").param("s", status.name()).param("at", Timestamp.from(Instant.now()))
				.param("id", userId).update();
	}

	@Override
	public long countActiveHolders(Role role) {
		return jdbc.sql("""
				SELECT count(*) FROM identity.user_roles r JOIN identity.users u ON u.id = r.user_id
				WHERE r.role_code = :r AND u.status = 'ACTIVE'""").param("r", role.name()).query(Long.class)
				.single();
	}

	@Override
	public void lockPrivilegeChanges() {
		jdbc.sql("SELECT pg_advisory_xact_lock(:l)").param("l", PRIVILEGE_LOCK).query().listOfRows();
	}
}
