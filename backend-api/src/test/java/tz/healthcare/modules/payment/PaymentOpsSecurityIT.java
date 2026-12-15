package tz.healthcare.modules.payment;

import static org.assertj.core.api.Assertions.assertThat;
import static org.springframework.test.web.servlet.result.MockMvcResultMatchers.status;

import java.util.Set;

import org.junit.jupiter.api.Test;
import org.springframework.test.web.servlet.MvcResult;
import tools.jackson.databind.JsonNode;

/** What staff and payers can see of refunds (threat model R10). */
class PaymentOpsSecurityIT extends RefundTestBase {

	private static final Set<String> FORBIDDEN_WORDS = Set.of("payer", "patient", "professional", "userid", "email", "phone", "name", "subject");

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
	void staffViewsNameNoOne() throws Exception {
		Paid p = paid(30_000);
		String support = support();
		String admin = admin();
		String refund = submittedRefund(support, admin, p.payment(), 5_000);
		dispute(p.payment(), newDisputeId(), 1_000, "OPEN", "OPENED").andExpect(status().isOk());
		for (String path : new String[] { "/payments?limit=50", "/payments/" + p.payment(), "/refunds?limit=50", "/refunds/" + refund,
				"/disputes?limit=50", "/reconciliation/exceptions?limit=50", "/reconciliation/statements" }) {
			noIdentity(tree(adminGet(support, path).andExpect(status().isOk()).andReturn()), path);
		}
		// no secret or provider-internal value either
		String detail = adminGet(admin, "/payments/" + p.payment()).andReturn().getResponse().getContentAsString();
		assertThat(detail).doesNotContain(merchantReference(p.payment())).doesNotContain(merchantRefundReference(refund));
	}

	@Test
	void aPayerSeesOnlyTheirOwnRefunds() throws Exception {
		Paid p = paid(30_000);
		refundDone(submittedRefund(support(), admin(), p.payment(), 5_000), 5_000);
		readPayment(p.patient(), p.payment()).andExpect(status().isOk());
		String other = patient();
		readPayment(other, p.payment()).andExpect(status().isNotFound());
		// a payer has no way into the staff routes
		adminGet(p.patient(), "/refunds").andExpect(status().isForbidden());
		adminGet(p.patient(), "/payments/" + p.payment()).andExpect(status().isForbidden());
		String view = readPayment(p.patient(), p.payment()).andReturn().getResponse().getContentAsString();
		assertThat(view).doesNotContain("requestedBy").doesNotContain("note").doesNotContain("decisionNote");
	}

	@Test
	void aMissingOrMalformedIdIsHandledQuietly() throws Exception {
		String support = support();
		adminGet(support, "/payments/not-a-uuid").andExpect(status().isBadRequest());
		adminGet(support, "/refunds/" + java.util.UUID.randomUUID()).andExpect(status().isNotFound());
		adminGet(support, "/payments/" + java.util.UUID.randomUUID()).andExpect(status().isNotFound());
	}
}
