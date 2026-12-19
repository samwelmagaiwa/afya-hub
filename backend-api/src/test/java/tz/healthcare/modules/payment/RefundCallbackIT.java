package tz.healthcare.modules.payment;

import static org.assertj.core.api.Assertions.assertThat;
import static org.springframework.test.web.servlet.result.MockMvcResultMatchers.status;

import java.time.Instant;
import java.util.ArrayList;
import java.util.List;
import java.util.concurrent.CountDownLatch;
import java.util.concurrent.ExecutorService;
import java.util.concurrent.Executors;
import java.util.concurrent.Future;

import org.junit.jupiter.api.Test;

/** The provider's refund callbacks: forged, unconfirmed, mismatched, replayed and racing (threat model R4, R5). */
class RefundCallbackIT extends RefundTestBase {

	private record Sent(Paid paid, String refund, long amount) {
	}

	private Sent sent(long paid, long refund) throws Exception {
		Paid p = paid(paid);
		return new Sent(p, submittedRefund(support(), admin(), p.payment(), refund), refund);
	}

	private String body(Sent s, String eventId, long amount, String currency, String status) {
		return "{\"eventId\":\"" + eventId + "\",\"type\":\"REFUND\",\"merchantReference\":\"" + merchantRefundReference(s.refund())
				+ "\",\"status\":\"" + status + "\",\"amount\":" + amount + ",\"currency\":\"" + currency + "\"}";
	}

	@Test
	void forgedRefundCallbacksAreRefused() throws Exception {
		Sent s = sent(30_000, 10_000);
		providerRefundSays(s.refund(), "SUCCEEDED");
		String body = body(s, newEventId(), 10_000, "TZS", "SUCCEEDED");
		long now = Instant.now().getEpochSecond();
		for (String header : new String[] { null, "", "garbage", sign("x".repeat(40), now, body), sign(SECRET, now - 400, body),
				sign(SECRET, now, body + " ") }) {
			callback("sandbox", header, body).andExpect(status().isUnauthorized());
		}
		assertThat(refundStatus(s.refund())).isEqualTo("SUBMITTED");
		assertThat(ledgerSum(s.paid().payment(), "debit", "PAYABLE_PROVIDER")).isZero();
	}

	@Test
	void successNeedsTheProvidersConfirmation() throws Exception {
		Sent s = sent(30_000, 10_000);
		// the callback says done, the provider's books say still pending
		refundCallback(s.refund(), 10_000, "SUCCEEDED").andExpect(status().isOk());
		assertThat(refundStatus(s.refund())).isEqualTo("SUBMITTED");
		// a claimed failure the provider does not confirm does nothing either
		refundCallback(s.refund(), 10_000, "FAILED").andExpect(status().isOk());
		assertThat(refundStatus(s.refund())).isEqualTo("SUBMITTED");
		assertThat(ledgerSum(s.paid().payment(), "debit", "PAYABLE_PROVIDER")).isZero();
		refundDone(s.refund(), 10_000);
		assertThat(refundStatus(s.refund())).isEqualTo("SUCCEEDED");
	}

	@Test
	void mismatchesAreRejected() throws Exception {
		Sent s = sent(30_000, 10_000);
		providerRefundSays(s.refund(), "SUCCEEDED");
		signedCallback(body(s, newEventId(), 9_999, "TZS", "SUCCEEDED")).andExpect(status().isOk());
		signedCallback(body(s, newEventId(), 10_001, "TZS", "SUCCEEDED")).andExpect(status().isOk());
		signedCallback(body(s, newEventId(), 10_000, "USD", "SUCCEEDED")).andExpect(status().isOk());
		signedCallback("{\"eventId\":\"" + newEventId() + "\",\"type\":\"REFUND\",\"merchantReference\":\"AFRUNKNOWNREFERENCE000\","
				+ "\"status\":\"SUCCEEDED\",\"amount\":10000,\"currency\":\"TZS\"}").andExpect(status().isOk());
		assertThat(refundStatus(s.refund())).isEqualTo("SUBMITTED");
		assertThat(ledgerSum(s.paid().payment(), "debit", "PAYABLE_PROVIDER")).isZero();
		assertThat(jdbc.queryForObject("select count(*) from payments.webhook_events where merchant_reference = ? and outcome = 'REJECTED'",
				Long.class, merchantRefundReference(s.refund()))).isEqualTo(3L);
	}

	@Test
	void aReplayChangesNothing() throws Exception {
		Sent s = sent(30_000, 10_000);
		providerRefundSays(s.refund(), "SUCCEEDED");
		String body = body(s, newEventId(), 10_000, "TZS", "SUCCEEDED");
		for (int i = 0; i < 3; i++) {
			signedCallback(body).andExpect(status().isOk());
		}
		signedCallback(body(s, newEventId(), 10_000, "TZS", "SUCCEEDED")).andExpect(status().isOk());
		assertThat(refundStatus(s.refund())).isEqualTo("SUCCEEDED");
		assertThat(ledgerSum(s.paid().payment(), "debit", "PAYABLE_PROVIDER")).isEqualTo(10_000);
		assertThat(jdbc.queryForObject("select count(*) from payments.refund_status_history where refund_id = ?::uuid and to_status = 'SUCCEEDED'",
				Long.class, s.refund())).isEqualTo(1L);
	}

	@Test
	void racingConfirmationsPostOnce() throws Exception {
		Sent s = sent(30_000, 12_000);
		providerRefundSays(s.refund(), "SUCCEEDED");
		ExecutorService pool = Executors.newFixedThreadPool(6);
		CountDownLatch go = new CountDownLatch(1);
		List<Future<Integer>> results = new ArrayList<>();
		for (int i = 0; i < 6; i++) {
			String event = i % 2 == 0 ? "evt_shared_refund" : newEventId();
			results.add(pool.submit(() -> {
				go.await();
				return signedCallback(body(s, event, 12_000, "TZS", "SUCCEEDED")).andReturn().getResponse().getStatus();
			}));
		}
		go.countDown();
		for (Future<Integer> f : results) {
			assertThat(f.get()).isEqualTo(200);
		}
		pool.shutdown();
		assertThat(refundStatus(s.refund())).isEqualTo("SUCCEEDED");
		assertThat(ledgerSum(s.paid().payment(), "debit", "PAYABLE_PROVIDER")).isEqualTo(12_000);
		assertThat(ledgerSum(s.paid().payment(), "credit", "GATEWAY_RECEIVABLE")).isEqualTo(12_000);
	}

	@Test
	void aConfirmedFailureFreesTheAmount() throws Exception {
		Sent s = sent(30_000, 30_000);
		providerRefundSays(s.refund(), "FAILED");
		refundCallback(s.refund(), 30_000, "FAILED").andExpect(status().isOk());
		assertThat(refundStatus(s.refund())).isEqualTo("FAILED");
		assertThat(activeRefunded(s.paid().payment())).isZero();
		// the money was not sent, so another refund of the full amount is possible
		String again = submittedRefund(support(), admin(), s.paid().payment(), 30_000);
		refundDone(again, 30_000);
		// a late success for the failed one changes nothing
		providerRefundSays(s.refund(), "SUCCEEDED");
		refundCallback(s.refund(), 30_000, "SUCCEEDED").andExpect(status().isOk());
		assertThat(refundStatus(s.refund())).isEqualTo("FAILED");
		assertThat(ledgerSum(s.paid().payment(), "debit", "PAYABLE_PROVIDER")).isEqualTo(30_000);
	}

	@Test
	void aRefundCallbackCannotTouchAPayment() throws Exception {
		Paid p = paid(15_000);
		signedCallback("{\"eventId\":\"" + newEventId() + "\",\"type\":\"REFUND\",\"merchantReference\":\"" + merchantReference(p.payment())
				+ "\",\"status\":\"SUCCEEDED\",\"amount\":15000,\"currency\":\"TZS\"}").andExpect(status().isOk());
		assertThat(paymentStatus(p.payment())).isEqualTo("SUCCEEDED");
		assertThat(ledgerRows(p.payment())).isEqualTo(2);
		// a payout callback naming a payment's reference finds no payout and changes nothing
		signedCallback("{\"eventId\":\"" + newEventId() + "\",\"type\":\"PAYOUT\",\"merchantReference\":\"" + merchantReference(p.payment())
				+ "\",\"status\":\"SUCCEEDED\",\"amount\":15000,\"currency\":\"TZS\"}").andExpect(status().isOk());
		assertThat(paymentStatus(p.payment())).isEqualTo("SUCCEEDED");
		assertThat(ledgerRows(p.payment())).isEqualTo(2);
		// and an unknown type is malformed
		signedCallback("{\"eventId\":\"" + newEventId() + "\",\"type\":\"TRANSFER\",\"merchantReference\":\"" + merchantReference(p.payment())
				+ "\",\"status\":\"SUCCEEDED\",\"amount\":15000,\"currency\":\"TZS\"}").andExpect(status().isBadRequest());
	}
}
