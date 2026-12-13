package tz.healthcare.modules.identity;

import static org.assertj.core.api.Assertions.assertThat;
import static org.springframework.test.web.servlet.request.MockMvcRequestBuilders.delete;
import static org.springframework.test.web.servlet.request.MockMvcRequestBuilders.post;
import static org.springframework.test.web.servlet.request.MockMvcRequestBuilders.put;
import static org.springframework.test.web.servlet.result.MockMvcResultMatchers.jsonPath;
import static org.springframework.test.web.servlet.result.MockMvcResultMatchers.status;

import java.util.UUID;

import org.junit.jupiter.api.Test;

import tz.healthcare.IntegrationTestBase;
import tz.healthcare.shared.security.Role;

/** The two administrator tiers (docs/security/ROLES_THREAT_MODEL.md, A1 and A2). */
class RoleManagementIT extends IntegrationTestBase {

	private String roleUrl(UUID user, String role) {
		return "/api/v1/admin/users/" + user + "/roles/" + role;
	}

	@Test
	void anAdmin_managesStaffRoles_butNotTheAdminTier() throws Exception {
		String admin = newSubject();
		grant(admin, Role.PLATFORM_ADMIN);
		UUID target = userId(newSubject());

		mvc.perform(as(put(roleUrl(target, "SUPPORT_AGENT")), admin)).andExpect(status().isOk());
		mvc.perform(as(put(roleUrl(target, "PLATFORM_ADMIN")), admin)).andExpect(status().isForbidden());
		mvc.perform(as(put(roleUrl(target, "SUPER_ADMIN")), admin)).andExpect(status().isForbidden());
		assertThat(jdbc.queryForList("select role_code from identity.user_roles where user_id = ?", String.class, target))
				.containsExactly("SUPPORT_AGENT");
	}

	@Test
	void anAdmin_cannotChangeOrSuspend_anAccountThatHoldsAnAdminTierRole() throws Exception {
		String admin = newSubject();
		String peer = newSubject();
		grant(admin, Role.PLATFORM_ADMIN);
		UUID peerId = grant(peer, Role.PLATFORM_ADMIN);
		String boss = newSubject();
		UUID bossId = grant(boss, Role.SUPER_ADMIN);

		for (UUID victim : new UUID[] { peerId, bossId }) {
			mvc.perform(as(post("/api/v1/admin/users/" + victim + "/suspension"), admin)).andExpect(status().isForbidden());
			mvc.perform(as(put(roleUrl(victim, "SUPPORT_AGENT")), admin)).andExpect(status().isForbidden());
			mvc.perform(as(delete(roleUrl(victim, "PLATFORM_ADMIN")), admin)).andExpect(status().isForbidden());
		}
		assertThat(jdbc.queryForObject("select status from identity.users where id = ?", String.class, peerId))
				.isEqualTo("ACTIVE");
		assertThat(jdbc.queryForObject("select status from identity.users where id = ?", String.class, bossId))
				.isEqualTo("ACTIVE");
	}

	@Test
	void aSuperAdmin_managesTheAdminTier() throws Exception {
		String boss = newSubject();
		grant(boss, Role.SUPER_ADMIN);
		UUID target = userId(newSubject());

		mvc.perform(as(put(roleUrl(target, "PLATFORM_ADMIN")), boss)).andExpect(status().isOk())
				.andExpect(jsonPath("$.roles[0]").value("PLATFORM_ADMIN"));
		mvc.perform(as(post("/api/v1/admin/users/" + target + "/suspension"), boss)).andExpect(status().isOk());
		mvc.perform(as(org.springframework.test.web.servlet.request.MockMvcRequestBuilders
				.delete("/api/v1/admin/users/" + target + "/suspension"), boss)).andExpect(status().isOk());
		mvc.perform(as(delete(roleUrl(target, "PLATFORM_ADMIN")), boss)).andExpect(status().isOk());
	}

	@Test
	void theLastSuperAdmin_cannotBeRemovedOrSuspended() throws Exception {
		String first = newSubject();
		String second = newSubject();
		UUID firstId = grant(first, Role.SUPER_ADMIN);
		UUID secondId = grant(second, Role.SUPER_ADMIN);
		jdbc.update("delete from identity.user_roles where role_code = 'SUPER_ADMIN' and user_id not in (?, ?)",
				firstId, secondId);

		// Two holders: one may remove the other.
		mvc.perform(as(delete(roleUrl(secondId, "SUPER_ADMIN")), first)).andExpect(status().isOk());
		// Only the first is left, and nobody may remove or suspend them, including a platform admin.
		String admin = newSubject();
		grant(admin, Role.PLATFORM_ADMIN);
		mvc.perform(as(delete(roleUrl(firstId, "SUPER_ADMIN")), admin)).andExpect(status().isForbidden());
		mvc.perform(as(post("/api/v1/admin/users/" + firstId + "/suspension"), admin)).andExpect(status().isForbidden());
		assertThat(jdbc.queryForObject("select count(*) from identity.user_roles where role_code = 'SUPER_ADMIN' and user_id = ?",
				Integer.class, firstId)).isEqualTo(1);
	}

	@Test
	void aSuperAdmin_hasNoClinicalAuditOrVerificationRights() throws Exception {
		String boss = newSubject();
		grant(boss, Role.SUPER_ADMIN);
		for (String path : new String[] { "/api/v1/audit/events", "/api/v1/admin/professional-verifications",
				"/api/v1/admin/facility-verifications" }) {
			mvc.perform(as(org.springframework.test.web.servlet.request.MockMvcRequestBuilders.get(path), boss))
					.andExpect(status().isForbidden());
		}
	}

	@Test
	void roleChanges_onAPasswordOnlyToken_areRefused() throws Exception {
		String boss = newSubject();
		grant(boss, Role.SUPER_ADMIN);
		UUID target = userId(newSubject());
		mvc.perform(asWithAcr(put(roleUrl(target, "SUPPORT_AGENT")), boss, "1")).andExpect(status().isForbidden());
		assertThat(jdbc.queryForList("select role_code from identity.user_roles where user_id = ?", String.class, target))
				.isEmpty();
	}
}
