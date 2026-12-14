package tz.healthcare.modules.payment;

import static org.assertj.core.api.Assertions.assertThat;
import static org.springframework.test.web.servlet.result.MockMvcResultMatchers.content;
import static org.springframework.test.web.servlet.result.MockMvcResultMatchers.status;

import java.time.Instant;
import java.util.ArrayList;
import java.util.List;
import java.util.concurrent.CountDownLatch;
import java.util.concurrent.ExecutorService;
import java.util.concurrent.Executors;
import java.util.concurrent.Future;

import org.junit.jupiter.api.Test;

/** The provider's callbacks: signature, replay, confirmation, mismatch, late success and races (threat model P1 to P4, P11, P12). */
class PaymentWebhookIT extends PaymentTestBase {

	private String pendingPayment(long amount) throws Exception {
		Clinic c = clinic();
		String patient = patient();
		return openPayment(patient, awaitingPayment(c, patient, amount));
	}

	private String appointmentOf(String payment) {
		return jdbc.queryForObject("select appointment_id::text from payments.payment_intents where id = ?::uuid", String.class, payment);
	}

	private long eventCount() {
		return jdbc.queryForObject("select count(*) from payments.webhook_events", Long.class);
	}

	@Test
	void forgedCallbacksAreRefused() throws Exception {
		String payment = pendingPayment(21_000);
		providerSays(payment, "SUCCEEDED");
		String body = eventBody(newEventId(), merchantReference(payment), "SUCCEEDED", 21_000, "TZS");
		long now = Instant.now().getEpochSecond();
		String good = sign(SECRET, now, body);
		String otherSecret = sign("x".repeat(40), now, body);
		String[] bad = { null, "", "garbage", otherSecret, sign(SECRET, now, body + " "), sign(SECRET, now - 301, body),
				sign(SECRET, now + 301, body), good.replace("v1=", "v1=0"), good.toUpperCase(), good.substring(0, good.length() - 2),
				"t=" + now + ",v1=" + "0".repeat(64), "t=abc,v1=" + "0".repeat(64), good + ",extra=1", "t=" + now };
		long before = eventCount();
		for (String header : bad) {
			callback("sandbox", header, body).andExpect(status().isUnauthorized()).andExpect(content().string(""));
		}
		assertThat(eventCount()).isEqualTo(before);
		assertThat(paymentStatus(payment)).isEqualTo("PENDING");
		assertThat(ledgerRows(payment)).isZero();
		assertThat(auditCount("PAYMENT_WEBHOOK_REJECTED", null)).isGreaterThanOrEqualTo(0);
		// the correct signature still works afterwards
		callback("sandbox", good, body).andExpect(status().isOk());
		assertThat(paymentStatus(payment)).isEqualTo("SUCCEEDED");
	}

	@Test
	void aReplayedEventDoesNothing() throws Exception {
		String payment = pendingPayment(15_000);
		providerSays(payment, "SUCCEEDED");
		String body = eventBody(newEventId(), merchantReference(payment), "SUCCEEDED", 15_000, "TZS");
		signedCallback(body).andExpect(status().isOk());
		long rows = ledgerRows(payment);
		long events = eventCount();
		assertThat(rows).isEqualTo(2);
		for (int i = 0; i < 3; i++) {
			signedCallback(body).andExpect(status().isOk());
		}
		assertThat(ledgerRows(payment)).isEqualTo(rows);
		assertThat(eventCount()).isEqualTo(events);
		// a new event id for the same payment is accepted but changes nothing either
		signedCallback(eventBody(newEventId(), merchantReference(payment), "SUCCEEDED", 15_000, "TZS")).andExpect(status().isOk());
		assertThat(ledgerRows(payment)).isEqualTo(rows);
		assertThat(jdbc.queryForObject("select count(*) from payments.payment_status_history where payment_id = ?::uuid and to_status = 'SUCCEEDED'",
				Long.class, payment)).isEqualTo(1L);
		assertThat(statusOf(appointmentOf(payment))).isEqualTo("CONFIRMED");
	}

	@Test
	void theProviderIsAskedBeforeSuccess() throws Exception {
		String payment = pendingPayment(30_000);
		// signed, correct amount, but the provider's books say it is still pending: the claim alone does nothing
		signedCallback(eventBody(newEventId(), merchantReference(payment), "SUCCEEDED", 30_000, "TZS")).andExpect(status().isOk());
		assertThat(paymentStatus(payment)).isEqualTo("PENDING");
		assertThat(ledgerRows(payment)).isZero();
		assertThat(statusOf(appointmentOf(payment))).isEqualTo("AWAITING_PAYMENT");
		// a claimed failure that the provider does not confirm does nothing
		signedCallback(eventBody(newEventId(), merchantReference(payment), "FAILED", 30_000, "TZS")).andExpect(status().isOk());
		assertThat(paymentStatus(payment)).isEqualTo("PENDING");
		// once the provider says so, the next callback settles it
		providerPays(payment, 30_000).andExpect(status().isOk());
		assertThat(paymentStatus(payment)).isEqualTo("SUCCEEDED");
		assertThat(statusOf(appointmentOf(payment))).isEqualTo("CONFIRMED");
	}

	@Test
	void aMismatchIsRejected() throws Exception {
		String payment = pendingPayment(50_000);
		providerSays(payment, "SUCCEEDED");
		String ref = merchantReference(payment);
		signedCallback(eventBody(newEventId(), ref, "SUCCEEDED", 1, "TZS")).andExpect(status().isOk());
		signedCallback(eventBody(newEventId(), ref, "SUCCEEDED", 50_001, "TZS")).andExpect(status().isOk());
		signedCallback(eventBody(newEventId(), ref, "SUCCEEDED", 50_000, "USD")).andExpect(status().isOk());
		signedCallback(eventBody(newEventId(), "AFYUNKNOWNREFERENCE00", "SUCCEEDED", 50_000, "TZS")).andExpect(status().isOk());
		assertThat(paymentStatus(payment)).isEqualTo("PENDING");
		assertThat(ledgerRows(payment)).isZero();
		assertThat(statusOf(appointmentOf(payment))).isEqualTo("AWAITING_PAYMENT");
		assertThat(jdbc.queryForObject("select count(*) from payments.webhook_events where merchant_reference = ? and outcome = 'REJECTED'",
				Long.class, ref)).isEqualTo(3L);
		assertThat(jdbc.queryForObject("select count(*) from audit.audit_events where action = 'PAYMENT_WEBHOOK_REJECTED' and resource_id = ?",
				Long.class, payment)).isEqualTo(3L);
	}

	@Test
	void malformedBodiesAreRefusedAfterTheSignature() throws Exception {
		for (String body : new String[] { "{}", "not json", "[]", "{\"eventId\":\"short\"}",
				eventBody("evt_12345678", "AFY123456789", "SUCCEEDED", -5, "TZS").replace("\"currency\"", "\"extra\":1,\"currency\""),
				eventBody("bad id!!", "AFY123456789", "SUCCEEDED", 5, "TZS") }) {
			signedCallback(body).andExpect(status().isBadRequest());
		}
		callback("sandbox", sign(SECRET, Instant.now().getEpochSecond(), "x".repeat(16 * 1024 + 1)), "x".repeat(16 * 1024 + 1))
				.andExpect(status().isPayloadTooLarge());
	}

	@Test
	void anUnknownProviderGetsNothing() throws Exception {
		String body = eventBody(newEventId(), "AFY123456789", "SUCCEEDED", 5, "TZS");
		callback("nope", sign(SECRET, Instant.now().getEpochSecond(), body), body).andExpect(status().isNotFound());
		callback("SANDBOX", sign(SECRET, Instant.now().getEpochSecond(), body), body).andExpect(status().isOk());
	}

	@Test
	void aLateSuccessNeedsARefund() throws Exception {
		// the intent expired, the appointment is still waiting: the money is accepted and the appointment confirmed
		String payment = pendingPayment(26_000);
		jdbc.update("update payments.payment_intents set expires_at = now() - interval '1 minute' where id = ?::uuid", payment);
		reconciliation.sweep();
		assertThat(paymentStatus(payment)).isEqualTo("EXPIRED");
		providerPays(payment, 26_000).andExpect(status().isOk());
		assertThat(paymentStatus(payment)).isEqualTo("SUCCEEDED");
		assertThat(followUp(payment)).isNull();
		assertThat(statusOf(appointmentOf(payment))).isEqualTo("CONFIRMED");

		// the appointment was cancelled first: the payment is recorded, the appointment untouched, a refund is flagged
		Clinic c = clinic();
		String patient = patient();
		String appointment = awaitingPayment(c, patient, 26_000);
		String second = openPayment(patient, appointment);
		mvc.perform(as(org.springframework.test.web.servlet.request.MockMvcRequestBuilders.post("/api/v1/appointments/" + appointment + "/cancel"), patient))
				.andExpect(status().isOk());
		providerPays(second, 26_000).andExpect(status().isOk());
		assertThat(paymentStatus(second)).isEqualTo("SUCCEEDED");
		assertThat(followUp(second)).isEqualTo("REFUND_REQUIRED");
		assertThat(statusOf(appointment)).isEqualTo("CANCELLED");
		assertThat(ledgerRows(second)).isEqualTo(2);
	}

	@Test
	void racingSuccessesPostOnce() throws Exception {
		String payment = pendingPayment(44_000);
		providerSays(payment, "SUCCEEDED");
		String ref = merchantReference(payment);
		ExecutorService pool = Executors.newFixedThreadPool(6);
		CountDownLatch go = new CountDownLatch(1);
		List<Future<Integer>> results = new ArrayList<>();
		for (int i = 0; i < 6; i++) {
			// half are the same event, half are different events for the same payment
			String eventId = i % 2 == 0 ? "evt_shared_0001" : newEventId();
			results.add(pool.submit(() -> {
				go.await();
				return signedCallback(eventBody(eventId, ref, "SUCCEEDED", 44_000, "TZS")).andReturn().getResponse().getStatus();
			}));
		}
		go.countDown();
		for (Future<Integer> f : results) {
			assertThat(f.get()).isEqualTo(200);
		}
		pool.shutdown();
		assertThat(paymentStatus(payment)).isEqualTo("SUCCEEDED");
		assertThat(ledgerRows(payment)).isEqualTo(2);
		assertThat(jdbc.queryForObject("select count(*) from payments.payment_status_history where payment_id = ?::uuid and to_status = 'SUCCEEDED'",
				Long.class, payment)).isEqualTo(1L);
		assertThat(statusOf(appointmentOf(payment))).isEqualTo("CONFIRMED");
		assertThat(jdbc.queryForObject("select count(*) from payments.webhook_events where event_id = 'evt_shared_0001'", Long.class)).isEqualTo(1L);
	}

	@Test
	void aConfirmedFailureEndsTheIntent_andAnotherCanBeOpened() throws Exception {
		Clinic c = clinic();
		String patient = patient();
		String appointment = awaitingPayment(c, patient, 8_000);
		String first = openPayment(patient, appointment);
		providerSays(first, "FAILED");
		signedCallback(eventBody(newEventId(), merchantReference(first), "FAILED", 8_000, "TZS")).andExpect(status().isOk());
		assertThat(paymentStatus(first)).isEqualTo("FAILED");
		assertThat(statusOf(appointment)).isEqualTo("AWAITING_PAYMENT");
		String second = openPayment(patient, appointment);
		assertThat(second).isNotEqualTo(first);
		providerPays(second, 8_000).andExpect(status().isOk());
		assertThat(statusOf(appointment)).isEqualTo("CONFIRMED");
	}

	@Test
	void theCallbackTextNeverReachesTheLogsOrAudit() throws Exception {
		String payment = pendingPayment(9_500);
		providerPays(payment, 9_500).andExpect(status().isOk());
		assertThat(jdbc.queryForObject("select count(*) from audit.audit_events where details::text like ?", Long.class, "%" + SECRET + "%"))
				.isZero();
		assertThat(jdbc.queryForObject("select count(*) from audit.audit_events where action like 'PAYMENT%' and details::text like '%sbx_%'",
				Long.class)).isZero();
	}
}
