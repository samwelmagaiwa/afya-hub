package tz.healthcare.modules.payment;

import static org.assertj.core.api.Assertions.assertThat;
import static org.assertj.core.api.Assertions.assertThatThrownBy;
import static org.springframework.test.web.servlet.request.MockMvcRequestBuilders.get;
import static org.springframework.test.web.servlet.request.MockMvcRequestBuilders.post;
import static org.springframework.test.web.servlet.result.MockMvcResultMatchers.jsonPath;
import static org.springframework.test.web.servlet.result.MockMvcResultMatchers.status;

import java.util.UUID;

import org.junit.jupiter.api.Test;

import tz.healthcare.shared.security.Role;

/** Who may ask for, decide and read refunds (threat model R2, R14). */
class RefundSecurityIT extends RefundTestBase {

	@Test
	void noOneApprovesTheirOwnRefund() throws Exception {
		Paid p = paid(30_000);
		// one account that holds both rights still cannot decide its own request
		String both = newSubject();
		grant(both, Role.SUPPORT_AGENT);
		grant(both, Role.PLATFORM_ADMIN);
		String mine = requested(both, p.payment(), 10_000);
		decideRefund(both, mine, "APPROVE", null).andExpect(status().isForbidden());
		decideRefund(both, mine, "REJECT", "Changed my mind").andExpect(status().isForbidden());
		assertThat(refundStatus(mine)).isEqualTo("REQUESTED");
		assertThat(providerRefunds(p.payment())).isZero();
		// someone else can
		decideRefund(admin(), mine, "APPROVE", null).andExpect(status().isOk()).andExpect(jsonPath("$.status").value("SUBMITTED"));
		// and the database refuses it even if the application did not
		String other = requested(support(), p.payment(), 5_000);
		assertThatThrownBy(() -> jdbc.update("update payments.refunds set status = 'APPROVED', decided_by = requested_by where id = ?::uuid", other))
				.rootCause().hasMessageContaining("refunds_four_eyes_ck");
	}

	@Test
	void onlyTheRightRolesAct() throws Exception {
		Paid p = paid(30_000);
		String nurse = p.clinic().nurse();
		String compliance = newSubject();
		grant(compliance, Role.COMPLIANCE_OFFICER);
		String superAdmin = newSubject();
		grant(superAdmin, Role.SUPER_ADMIN);
		String admin = admin();
		String support = support();
		String refund = requested(support, p.payment(), 3_000);

		String[] outsiders = { p.patient(), nurse, p.clinic().owner(), officer(), compliance, superAdmin, newSubject() };
		for (String who : outsiders) {
			requestRefund(who, p.payment(), 1_000, "GOODWILL", "Not allowed", key()).andExpect(status().isForbidden());
			decideRefund(who, refund, "APPROVE", null).andExpect(status().isForbidden());
			adminGet(who, "/payments").andExpect(status().isForbidden());
			adminGet(who, "/payments/" + p.payment()).andExpect(status().isForbidden());
			adminGet(who, "/refunds").andExpect(status().isForbidden());
			adminGet(who, "/disputes").andExpect(status().isForbidden());
			adminGet(who, "/reconciliation/exceptions").andExpect(status().isForbidden());
			adminGet(who, "/reconciliation/statements").andExpect(status().isForbidden());
			mvc.perform(json(as(post("/api/v1/admin/reconciliation/exceptions/" + UUID.randomUUID() + "/resolution"), who), "{\"note\":\"x\"}"))
					.andExpect(status().isForbidden());
		}
		// support asks but cannot decide or resolve; the administrator decides but cannot ask
		decideRefund(support, refund, "APPROVE", null).andExpect(status().isForbidden());
		requestRefund(admin, p.payment(), 1_000, "GOODWILL", "Admins do not ask", key()).andExpect(status().isForbidden());
		mvc.perform(json(as(post("/api/v1/admin/reconciliation/exceptions/" + UUID.randomUUID() + "/resolution"), support), "{\"note\":\"x\"}"))
				.andExpect(status().isForbidden());
		adminGet(support, "/payments").andExpect(status().isOk());
		adminGet(admin, "/payments").andExpect(status().isOk());
		assertThat(refundStatus(refund)).isEqualTo("REQUESTED");
	}

	@Test
	void anonymousCallersAreRefused() throws Exception {
		UUID id = UUID.randomUUID();
		mvc.perform(get("/api/v1/admin/payments")).andExpect(status().isUnauthorized());
		mvc.perform(get("/api/v1/admin/payments/" + id)).andExpect(status().isUnauthorized());
		mvc.perform(post("/api/v1/admin/payments/" + id + "/refunds").contentType("application/json").content("{}")).andExpect(status().isUnauthorized());
		mvc.perform(post("/api/v1/admin/refunds/" + id + "/decision").contentType("application/json").content("{}")).andExpect(status().isUnauthorized());
		mvc.perform(get("/api/v1/admin/refunds")).andExpect(status().isUnauthorized());
		mvc.perform(get("/api/v1/admin/disputes")).andExpect(status().isUnauthorized());
		mvc.perform(get("/api/v1/admin/reconciliation/exceptions")).andExpect(status().isUnauthorized());
	}

	@Test
	void everyStaffReadIsAudited() throws Exception {
		Paid p = paid(10_000);
		String support = support();
		long before = auditCount("PAYMENT_OPS_READ", userId(support));
		adminGet(support, "/payments").andExpect(status().isOk());
		adminGet(support, "/payments/" + p.payment()).andExpect(status().isOk());
		adminGet(support, "/refunds").andExpect(status().isOk());
		adminGet(support, "/disputes").andExpect(status().isOk());
		adminGet(support, "/reconciliation/exceptions").andExpect(status().isOk());
		adminGet(support, "/reconciliation/statements").andExpect(status().isOk());
		assertThat(auditCount("PAYMENT_OPS_READ", userId(support)) - before).isEqualTo(6);
		requested(support, p.payment(), 1_000);
		assertThat(auditCount("PAYMENT_REFUND_REQUESTED", userId(support))).isEqualTo(1);
	}

	@Test
	void listsAreCappedAndFiltersValidated() throws Exception {
		String support = support();
		for (String bad : new String[] { "/payments?limit=51", "/payments?limit=0", "/payments?offset=-1", "/payments?offset=10001",
				"/payments?status=BAD", "/refunds?status=BAD", "/refunds?limit=abc", "/disputes?status=BAD" }) {
			adminGet(support, bad).andExpect(status().isBadRequest());
		}
		adminGet(support, "/payments?followUp=BAD").andExpect(status().isUnprocessableContent());
		adminGet(support, "/reconciliation/exceptions?status=BAD").andExpect(status().isUnprocessableContent());
		adminGet(support, "/payments?limit=50&offset=0&status=SUCCEEDED").andExpect(status().isOk());
		adminGet(support, "/refunds?status=REQUESTED&limit=1").andExpect(status().isOk());
	}
}
