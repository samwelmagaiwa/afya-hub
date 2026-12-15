package tz.healthcare.modules.payment;

import static org.assertj.core.api.Assertions.assertThat;
import static org.springframework.test.web.servlet.result.MockMvcResultMatchers.jsonPath;
import static org.springframework.test.web.servlet.result.MockMvcResultMatchers.status;

import java.util.ArrayList;
import java.util.List;
import java.util.concurrent.CountDownLatch;
import java.util.concurrent.ExecutorService;
import java.util.concurrent.Executors;
import java.util.concurrent.Future;

import org.junit.jupiter.api.Test;

/** Requesting, approving and confirming refunds, and the limits on how much can go back (threat model R1, R3). */
class RefundIT extends RefundTestBase {

	@Test
	void aRefundIsRequestedApprovedAndConfirmed() throws Exception {
		Paid p = paid(40_000);
		String support = support();
		String admin = admin();
		String first = read(requestRefund(support, p.payment(), 15_000, "SERVICE_ISSUE", "Visit was cut short", key())
				.andExpect(status().isCreated()).andExpect(jsonPath("$.status").value("REQUESTED"))
				.andExpect(jsonPath("$.source").value("MANUAL")).andExpect(jsonPath("$.requestedByMe").value(true)), "$.id");
		// nothing has gone to the provider yet
		assertThat(providerRefunds(p.payment())).isZero();
		decideRefund(admin, first, "APPROVE", null).andExpect(status().isOk()).andExpect(jsonPath("$.status").value("SUBMITTED"))
				.andExpect(jsonPath("$.requestedByMe").value(false));
		assertThat(providerRefunds(p.payment())).isEqualTo(1);
		refundDone(first, 15_000);
		assertThat(refundStatus(first)).isEqualTo("SUCCEEDED");
		assertThat(ledgerSum(p.payment(), "debit", "PAYABLE_PROVIDER")).isEqualTo(15_000);
		assertThat(ledgerSum(p.payment(), "credit", "GATEWAY_RECEIVABLE")).isEqualTo(15_000);
		readPayment(p.patient(), p.payment()).andExpect(status().isOk()).andExpect(jsonPath("$.refundedAmount").value(15_000))
				.andExpect(jsonPath("$.refundState").value("PARTIAL")).andExpect(jsonPath("$.refunds[0].status").value("SUCCEEDED"))
				.andExpect(jsonPath("$.status").value("SUCCEEDED"));
		adminGet(support, "/payments/" + p.payment()).andExpect(status().isOk()).andExpect(jsonPath("$.payment.refundableAmount").value(25_000));

		String second = submittedRefund(support, admin, p.payment(), 25_000);
		refundDone(second, 25_000);
		readPayment(p.patient(), p.payment()).andExpect(jsonPath("$.refundState").value("FULL")).andExpect(jsonPath("$.refundedAmount").value(40_000));
		requestRefund(support, p.payment(), 1, "GOODWILL", "One more", key()).andExpect(status().isUnprocessableContent());
		assertThat(ledgerSum(p.payment(), "debit", "PAYABLE_PROVIDER")).isEqualTo(40_000);
		// the books still balance
		assertThat(ledgerSum(p.payment(), "debit", "GATEWAY_RECEIVABLE") - ledgerSum(p.payment(), "credit", "GATEWAY_RECEIVABLE")).isEqualTo(0);
	}

	@Test
	void parallelRequestsCannotRefundMoreThanWasPaid() throws Exception {
		Paid p = paid(50_000);
		String support = support();
		ExecutorService pool = Executors.newFixedThreadPool(4);
		CountDownLatch go = new CountDownLatch(1);
		List<Future<Integer>> results = new ArrayList<>();
		for (int i = 0; i < 4; i++) {
			results.add(pool.submit(() -> {
				go.await();
				return requestRefund(support, p.payment(), 30_000, "GOODWILL", "Parallel", key()).andReturn().getResponse().getStatus();
			}));
		}
		go.countDown();
		int created = 0;
		for (Future<Integer> f : results) {
			int code = f.get();
			assertThat(code).isIn(201, 422);
			created += code == 201 ? 1 : 0;
		}
		pool.shutdown();
		assertThat(created).isEqualTo(1);
		assertThat(activeRefunded(p.payment())).isEqualTo(30_000);
		// and the database refuses it even if the application did not
		org.assertj.core.api.Assertions.assertThatThrownBy(() -> jdbc.update("insert into payments.refunds (id, intent_id, amount, currency, reason, "
				+ "source, status, requested_by, note, merchant_refund_reference, created_at, updated_at) select gen_random_uuid(), id, 30000, 'TZS', "
				+ "'GOODWILL', 'MANUAL', 'REQUESTED', gen_random_uuid(), 'x', 'AFR' || replace(gen_random_uuid()::text, '-', ''), now(), now() "
				+ "from payments.payment_intents where id = ?::uuid", p.payment())).rootCause().hasMessageContaining("exceed the amount paid");
	}

	@Test
	void onlyPaidPaymentsAreRefundedForWhatIsLeft() throws Exception {
		String support = support();
		// a payment that was opened but never paid
		Clinic c = clinic();
		String patient = patient();
		String unpaid = openPayment(patient, awaitingPayment(c, patient, 9_000));
		requestRefund(support, unpaid, 1_000, "GOODWILL", "Nothing was paid", key()).andExpect(status().isUnprocessableContent());
		requestRefund(support, java.util.UUID.randomUUID().toString(), 1_000, "GOODWILL", "No such payment", key()).andExpect(status().isNotFound());

		Paid p = paid(50_000);
		requestRefund(support, p.payment(), 50_001, "GOODWILL", "Too much", key()).andExpect(status().isUnprocessableContent());
		String big = requested(support, p.payment(), 40_000);
		requestRefund(support, p.payment(), 20_000, "GOODWILL", "More than is left", key()).andExpect(status().isUnprocessableContent());
		// rejecting frees the amount again
		decideRefund(admin(), big, "REJECT", "Not agreed").andExpect(status().isOk());
		requestRefund(support, p.payment(), 20_000, "GOODWILL", "Now it fits", key()).andExpect(status().isCreated());
		assertThat(activeRefunded(p.payment())).isEqualTo(20_000);
	}

	@Test
	void hostileRequestsAreRefused() throws Exception {
		Paid p = paid(30_000);
		String support = support();
		for (Object amount : new Object[] { 0, -5, "1.5", "1000.75", 10_000_001, "\"abc\"", "null" }) {
			int code = requestRefund(support, p.payment(), amount, "GOODWILL", "Hostile amount", key()).andReturn().getResponse().getStatus();
			assertThat(code).as("amount " + amount).isIn(400, 422);
		}
		for (String reason : new String[] { null, "NOPE", "APPOINTMENT_CANCELLED", "APPOINTMENT_NOT_PAYABLE", "goodwill" }) {
			int code = requestRefund(support, p.payment(), 1_000, reason, "Bad reason", key()).andReturn().getResponse().getStatus();
			assertThat(code).as("reason " + reason).isIn(400, 422);
		}
		for (String note : new String[] { null, "", "   ", "<script>alert(1)</script>", "line\nbreak", "x".repeat(201), "a > b" }) {
			int code = requestRefund(support, p.payment(), 1_000, "GOODWILL", note, key()).andReturn().getResponse().getStatus();
			assertThat(code).as("note " + note).isIn(400, 422);
		}
		// no key, and a field the API does not define
		requestRefund(support, p.payment(), 1_000, "GOODWILL", "No key", null).andExpect(status().isUnprocessableContent());
		mvc.perform(json(as(org.springframework.test.web.servlet.request.MockMvcRequestBuilders.post("/api/v1/admin/payments/" + p.payment() + "/refunds"), support),
				"{\"amount\":1000,\"reason\":\"GOODWILL\",\"note\":\"Extra\",\"status\":\"SUCCEEDED\"}").header("Idempotency-Key", key()))
				.andExpect(status().isBadRequest());
		assertThat(refundCount(p.payment())).isZero();
	}

	@Test
	void aRejectedRefundSendsNothing_andTheFirstDecisionStands() throws Exception {
		Paid p = paid(20_000);
		String support = support();
		String admin = admin();
		String id = requested(support, p.payment(), 5_000);
		decideRefund(admin, id, "REJECT", null).andExpect(status().isUnprocessableContent());
		decideRefund(admin, id, "MAYBE", "x").andExpect(status().isUnprocessableContent());
		decideRefund(admin, id, "REJECT", "Not warranted").andExpect(status().isOk()).andExpect(jsonPath("$.status").value("REJECTED"))
				.andExpect(jsonPath("$.decisionNote").value("Not warranted"));
		// deciding again changes nothing
		decideRefund(admin, id, "APPROVE", null).andExpect(status().isOk()).andExpect(jsonPath("$.status").value("REJECTED"));
		decideRefund(admin(), id, "APPROVE", null).andExpect(status().isOk()).andExpect(jsonPath("$.status").value("REJECTED"));
		assertThat(providerRefunds(p.payment())).isZero();
		assertThat(activeRefunded(p.payment())).isZero();
	}

	@Test
	void aRepeatedRequestIsTheSameRefund() throws Exception {
		Paid p = paid(20_000);
		String support = support();
		String key = key();
		String first = read(requestRefund(support, p.payment(), 5_000, "DUPLICATE_PAYMENT", "Paid twice", key).andExpect(status().isCreated()), "$.id");
		String again = read(requestRefund(support, p.payment(), 5_000, "DUPLICATE_PAYMENT", "Paid twice", key).andExpect(status().isCreated()), "$.id");
		assertThat(again).isEqualTo(first);
		requestRefund(support, p.payment(), 6_000, "DUPLICATE_PAYMENT", "Paid twice", key).andExpect(status().isUnprocessableContent());
		assertThat(refundCount(p.payment())).isEqualTo(1);
	}
}
