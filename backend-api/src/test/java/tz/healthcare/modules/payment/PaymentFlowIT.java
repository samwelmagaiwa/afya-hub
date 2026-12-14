package tz.healthcare.modules.payment;

import static org.assertj.core.api.Assertions.assertThat;
import static org.springframework.test.web.servlet.result.MockMvcResultMatchers.jsonPath;
import static org.springframework.test.web.servlet.result.MockMvcResultMatchers.status;

import org.junit.jupiter.api.Test;

/** The whole journey and the sweep (threat model D3, D9, D10). */
class PaymentFlowIT extends PaymentTestBase {

	@Test
	void theWholeJourney() throws Exception {
		Clinic c = clinic();
		String patient = patient();
		String slot = pricedSlot(c, 300, 45_000);
		String id = read(bookWithTotal(patient, slot, 45_000L).andExpect(status().isCreated()), "$.id");
		decide(c.nurse(), id, "ACCEPT").andExpect(status().isOk());
		String payment = openPayment(patient, id);
		readPayment(patient, payment).andExpect(status().isOk()).andExpect(jsonPath("$.status").value("PENDING"));
		providerPays(payment, 45_000).andExpect(status().isOk());
		readPayment(patient, payment).andExpect(status().isOk()).andExpect(jsonPath("$.status").value("SUCCEEDED"))
				.andExpect(jsonPath("$.settledAt").isNotEmpty());
		assertThat(statusOf(id)).isEqualTo("CONFIRMED");
		relay.deliverPending();
		inbox(patient).andExpect(jsonPath("$.items[?(@.kind=='APPOINTMENT_CONFIRMED')]").isNotEmpty());
		inbox(c.nurse()).andExpect(jsonPath("$.items[?(@.kind=='APPOINTMENT_PAID')]").isNotEmpty());
		assertThat(auditCount("PAYMENT_INTENT_CREATED", userId(patient))).isEqualTo(1);
		assertThat(jdbc.queryForObject("select count(*) from audit.audit_events where action = 'PAYMENT_SUCCEEDED' and resource_id = ?",
				Long.class, payment)).isEqualTo(1L);
		assertThat(jdbc.queryForObject("select count(*) from audit.audit_events where action = 'APPOINTMENT_PAID' and resource_id = ?",
				Long.class, id)).isEqualTo(1L);
		// the visit can go ahead as for any confirmed appointment
		startsIn(id, 10);
		mvc.perform(as(org.springframework.test.web.servlet.request.MockMvcRequestBuilders.post("/api/v1/appointments/" + id + "/check-in"), c.owner()))
				.andExpect(status().isOk());
	}

	@Test
	void theSweepFlagsAndExpires() throws Exception {
		Clinic c = clinic();
		String patient = patient();
		// 1. a live intent past its time expires
		String a = awaitingPayment(c, patient, 11_000);
		String intentA = openPayment(patient, a);
		jdbc.update("update payments.payment_intents set expires_at = now() - interval '1 second' where id = ?::uuid", intentA);
		// 2. a live intent whose appointment was cancelled expires
		Clinic d = clinic();
		String b = awaitingPayment(d, patient, 11_000);
		String intentB = openPayment(patient, b);
		mvc.perform(as(org.springframework.test.web.servlet.request.MockMvcRequestBuilders.post("/api/v1/appointments/" + b + "/cancel"), patient))
				.andExpect(status().isOk());
		// 3. a paid intent whose appointment is cancelled afterwards is flagged for a refund
		Clinic e = clinic();
		String f = awaitingPayment(e, patient, 11_000);
		String intentF = openPayment(patient, f);
		providerPays(intentF, 11_000).andExpect(status().isOk());
		mvc.perform(as(org.springframework.test.web.servlet.request.MockMvcRequestBuilders.post("/api/v1/appointments/" + f + "/cancel"), patient))
				.andExpect(status().isOk());
		// 4. a paid intent whose appointment stands is left alone
		Clinic g = clinic();
		String h = awaitingPayment(g, patient, 11_000);
		String intentH = openPayment(patient, h);
		providerPays(intentH, 11_000).andExpect(status().isOk());

		var summary = reconciliation.sweep();
		assertThat(summary.expired()).isGreaterThanOrEqualTo(2);
		assertThat(summary.refundsFlagged()).isGreaterThanOrEqualTo(1);
		assertThat(paymentStatus(intentA)).isEqualTo("EXPIRED");
		assertThat(paymentStatus(intentB)).isEqualTo("EXPIRED");
		assertThat(followUp(intentF)).isEqualTo("REFUND_REQUIRED");
		assertThat(followUp(intentH)).isNull();
		assertThat(paymentStatus(intentH)).isEqualTo("SUCCEEDED");
		// running again changes nothing
		var again = reconciliation.sweep();
		assertThat(again.refundsFlagged()).isZero();
		assertThat(followUp(intentF)).isEqualTo("REFUND_REQUIRED");
	}
}
