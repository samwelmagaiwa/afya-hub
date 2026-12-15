package tz.healthcare.modules.payment;

import static org.assertj.core.api.Assertions.assertThat;
import static org.springframework.test.web.servlet.result.MockMvcResultMatchers.jsonPath;
import static org.springframework.test.web.servlet.result.MockMvcResultMatchers.status;

import org.junit.jupiter.api.Test;

/** Disputes opened and closed only by the provider; an open one blocks refunds; a lost one books the loss once (threat model R7). */
class DisputeIT extends RefundTestBase {

	@Test
	void anOpenDisputeBlocksRefundsAndAWonOneFreesThem() throws Exception {
		Paid p = paid(30_000);
		String id = newDisputeId();
		dispute(p.payment(), id, 30_000, "OPEN", "OPENED").andExpect(status().isOk());
		assertThat(disputeStatus(id)).isEqualTo("OPEN");
		readPayment(p.patient(), p.payment()).andExpect(jsonPath("$.disputed").value(true));
		String support = support();
		requestRefund(support, p.payment(), 1_000, "GOODWILL", "While in dispute", key()).andExpect(status().isUnprocessableContent());
		adminGet(support, "/disputes?status=OPEN").andExpect(status().isOk()).andExpect(jsonPath("$.items[0].status").value("OPEN"));
		// the provider closes it in our favour
		dispute(p.payment(), id, 30_000, "WON", "WON").andExpect(status().isOk());
		assertThat(disputeStatus(id)).isEqualTo("WON");
		assertThat(ledgerRows(p.payment())).isEqualTo(2);
		readPayment(p.patient(), p.payment()).andExpect(jsonPath("$.disputed").value(false));
		requestRefund(support, p.payment(), 1_000, "GOODWILL", "After the dispute", key()).andExpect(status().isCreated());
	}

	@Test
	void aLostDisputeBooksTheLossOnceAndTakesTheMoneyOutOfRefunds() throws Exception {
		Paid p = paid(30_000);
		String id = newDisputeId();
		dispute(p.payment(), id, 20_000, "OPEN", "OPENED").andExpect(status().isOk());
		dispute(p.payment(), id, 20_000, "LOST", "LOST").andExpect(status().isOk());
		// the same close again, and again with a new event id: nothing more is booked
		dispute(p.payment(), id, 20_000, "LOST", "LOST").andExpect(status().isOk());
		disputeCallback(p.payment(), id, 20_000, "LOST").andExpect(status().isOk());
		assertThat(disputeStatus(id)).isEqualTo("LOST");
		assertThat(ledgerSum(p.payment(), "debit", "DISPUTE_LOSSES")).isEqualTo(20_000);
		assertThat(ledgerSum(p.payment(), "credit", "GATEWAY_RECEIVABLE")).isEqualTo(20_000);
		// only what was not lost can still be refunded
		String support = support();
		requestRefund(support, p.payment(), 10_001, "GOODWILL", "More than is left", key()).andExpect(status().isUnprocessableContent());
		requestRefund(support, p.payment(), 10_000, "GOODWILL", "What is left", key()).andExpect(status().isCreated());
		adminGet(support, "/payments/" + p.payment()).andExpect(jsonPath("$.disputes[0].status").value("LOST"));
	}

	@Test
	void aDisputeTheProviderDoesNotKnowIsIgnored() throws Exception {
		Paid p = paid(30_000);
		// the callback says a dispute opened; the provider has no such dispute
		disputeCallback(p.payment(), newDisputeId(), 30_000, "OPENED").andExpect(status().isOk());
		assertThat(jdbc.queryForObject("select count(*) from payments.disputes where intent_id = ?::uuid", Long.class, p.payment())).isZero();
		readPayment(p.patient(), p.payment()).andExpect(jsonPath("$.disputed").value(false));
	}

	@Test
	void mismatchedDisputesAreRejected() throws Exception {
		Paid p = paid(30_000);
		Paid other = paid(30_000);
		String id = newDisputeId();
		dispute(p.payment(), id, 30_000, "OPEN", "OPENED").andExpect(status().isOk());
		// more than was paid, wrong payment, an unpaid payment
		dispute(p.payment(), newDisputeId(), 30_001, "OPEN", "OPENED").andExpect(status().isOk());
		disputeCallback(other.payment(), id, 30_000, "LOST").andExpect(status().isOk());
		disputeCallback(p.payment(), id, 29_000, "LOST").andExpect(status().isOk());
		Clinic c = clinic();
		String patient = patient();
		String unpaid = openPayment(patient, awaitingPayment(c, patient, 5_000));
		dispute(unpaid, newDisputeId(), 5_000, "OPEN", "OPENED").andExpect(status().isOk());
		assertThat(disputeStatus(id)).isEqualTo("OPEN");
		assertThat(jdbc.queryForObject("select count(*) from payments.disputes where intent_id = ?::uuid", Long.class, other.payment())).isZero();
		assertThat(jdbc.queryForObject("select count(*) from payments.disputes where intent_id = ?::uuid", Long.class, unpaid)).isZero();
		assertThat(jdbc.queryForObject("select count(*) from payments.disputes where intent_id = ?::uuid", Long.class, p.payment())).isEqualTo(1L);
		assertThat(ledgerSum(p.payment(), "debit", "DISPUTE_LOSSES")).isZero();
	}

	@Test
	void aClosedDisputeStaysClosed() throws Exception {
		Paid p = paid(30_000);
		String id = newDisputeId();
		dispute(p.payment(), id, 30_000, "WON", "WON").andExpect(status().isOk());
		// the provider's books are changed later: our record does not flip
		dispute(p.payment(), id, 30_000, "LOST", "LOST").andExpect(status().isOk());
		assertThat(disputeStatus(id)).isEqualTo("WON");
		assertThat(ledgerSum(p.payment(), "debit", "DISPUTE_LOSSES")).isZero();
	}

	@Test
	void forgedDisputeCallbacksAreRefused() throws Exception {
		Paid p = paid(30_000);
		String id = newDisputeId();
		String body = "{\"eventId\":\"" + newEventId() + "\",\"type\":\"DISPUTE\",\"merchantReference\":\"" + merchantReference(p.payment())
				+ "\",\"referenceId\":\"" + id + "\",\"status\":\"LOST\",\"amount\":30000,\"currency\":\"TZS\"}";
		callback("sandbox", sign("x".repeat(40), java.time.Instant.now().getEpochSecond(), body), body).andExpect(status().isUnauthorized());
		// a dispute with no reference id, a bad one, and a reference id on a payment callback are all malformed
		for (String bad : new String[] {
				"{\"eventId\":\"" + newEventId() + "\",\"type\":\"DISPUTE\",\"merchantReference\":\"" + merchantReference(p.payment()) + "\",\"status\":\"LOST\",\"amount\":30000,\"currency\":\"TZS\"}",
				"{\"eventId\":\"" + newEventId() + "\",\"type\":\"DISPUTE\",\"merchantReference\":\"" + merchantReference(p.payment()) + "\",\"referenceId\":\"a b\",\"status\":\"LOST\",\"amount\":30000,\"currency\":\"TZS\"}",
				"{\"eventId\":\"" + newEventId() + "\",\"type\":\"PAYMENT\",\"merchantReference\":\"" + merchantReference(p.payment()) + "\",\"referenceId\":\"" + id + "\",\"status\":\"SUCCEEDED\",\"amount\":30000,\"currency\":\"TZS\"}" }) {
			signedCallback(bad).andExpect(status().isBadRequest());
		}
		assertThat(jdbc.queryForObject("select count(*) from payments.disputes where intent_id = ?::uuid", Long.class, p.payment())).isZero();
	}
}
