package tz.healthcare.modules.payment;

import static org.assertj.core.api.Assertions.assertThat;
import static org.springframework.test.web.servlet.result.MockMvcResultMatchers.status;

import java.util.Set;

import org.junit.jupiter.api.Test;
import org.springframework.test.web.servlet.MvcResult;

import tools.jackson.databind.JsonNode;
import tz.healthcare.modules.appointment.AppointmentTestBase.Clinic;

/** What staff see of payouts: ids, amounts, states, notes and a masked number; never a name or a full number (threat model C10, Q7). */
class PayoutOpsSecurityIT extends PayoutTestBase {

	private static final Set<String> FORBIDDEN_WORDS = Set.of("payer", "patient", "userid", "email", "phone", "name", "subject", "number", "cipher",
			"blind");

	private void noIdentity(JsonNode node, String path) {
		if (node.isObject()) {
			node.propertyNames().forEach(f -> {
				String lower = f.toLowerCase();
				assertThat(FORBIDDEN_WORDS.stream().noneMatch(lower::contains)).as("field " + path + "." + f).isTrue();
				noIdentity(node.get(f), path + "." + f);
			});
		}
		else if (node.isArray()) {
			node.forEach(n -> noIdentity(n, path + "[]"));
		}
	}

	private JsonNode tree(MvcResult r) throws Exception {
		return new tools.jackson.databind.ObjectMapper().readTree(r.getResponse().getContentAsString());
	}

	@Test
	void staffViewsNameNoOneAndHideTheNumber() throws Exception {
		Clinic c = clinic();
		earn(c, 100_000, 10);
		String number = newNumber();
		activeDestination(c.nurse(), number);
		String support = support();
		String admin = admin();
		String id = submittedPayout(c.nurse(), support, admin, 30_000);
		String full = "255" + number.substring(1);
		for (String path : new String[] { "/payouts?limit=50", "/payouts/" + id, "/payouts?status=SUBMITTED" }) {
			MvcResult r = adminGet(support, path).andExpect(status().isOk()).andReturn();
			noIdentity(tree(r), path);
			String body = r.getResponse().getContentAsString();
			assertThat(body).doesNotContain(full).doesNotContain(number).doesNotContain(merchantPayoutReference(id));
		}
		String detail = adminGet(admin, "/payouts/" + id).andReturn().getResponse().getContentAsString();
		assertThat(detail).contains("255*****" + full.substring(9)).contains("\"SUBMITTED\"");
		// Reading is audited.
		assertThat(jdbc.queryForObject("select count(*) from audit.audit_events where action = 'PAYMENT_OPS_READ' and resource_id like 'payout%'", Long.class))
				.isGreaterThanOrEqualTo(4L);
		// The professional's own view has the mask and nothing of the staff's notes or ids.
		String mine = mvc.perform(as(org.springframework.test.web.servlet.request.MockMvcRequestBuilders.get("/api/v1/payouts"), c.nurse()))
				.andReturn().getResponse().getContentAsString();
		assertThat(mine).doesNotContain(full).doesNotContain(number).doesNotContain("reviewedBy").doesNotContain("decidedBy");
		// Not in the audit trail or in the database in clear either.
		assertThat(jdbc.queryForObject("select count(*) from audit.audit_events where details like ? or details like ?", Long.class,
				"%" + full + "%", "%" + number + "%")).isZero();
		assertThat(jdbc.queryForObject("select count(*) from payments.payouts where destination_mask like ?", Long.class, "%" + full + "%")).isZero();
	}
}
