package tz.healthcare.modules.payment;

import static org.assertj.core.api.Assertions.assertThat;
import static org.springframework.test.web.servlet.request.MockMvcRequestBuilders.get;
import static org.springframework.test.web.servlet.request.MockMvcRequestBuilders.post;
import static org.springframework.test.web.servlet.result.MockMvcResultMatchers.status;

import java.util.UUID;

import org.junit.jupiter.api.Test;

/** Who may pay and who may read, and what the client cannot choose (threat model P5, P6, P14). */
class PaymentSecurityIT extends PaymentTestBase {

	@Test
	void onlyThePayerCreatesAndReads() throws Exception {
		Clinic c = clinic();
		String patient = patient();
		String appointment = awaitingPayment(c, patient, 18_000);
		// not patients at all
		for (String who : new String[] { c.nurse(), c.owner(), memberOf(c.facility(), "STAFF"), officer(), newSubject() }) {
			intent(who, appointment, key()).andExpect(status().isForbidden());
		}
		// another patient is told the appointment does not exist
		String stranger = patient();
		intent(stranger, appointment, key()).andExpect(status().isNotFound());
		assertThat(jdbc.queryForObject("select count(*) from payments.payment_intents where appointment_id = ?::uuid", Long.class,
				appointment)).isZero();
		String payment = openPayment(patient, appointment);
		readPayment(patient, payment).andExpect(status().isOk());
		for (String who : new String[] { stranger, c.nurse(), c.owner(), memberOf(c.facility(), "ADMIN"), officer(), newSubject() }) {
			readPayment(who, payment).andExpect(status().isNotFound());
		}
		readPayment(patient, UUID.randomUUID().toString()).andExpect(status().isNotFound());
	}

	@Test
	void theClientCannotChooseTheAmount() throws Exception {
		Clinic c = clinic();
		String patient = patient();
		String appointment = awaitingPayment(c, patient, 18_000);
		for (String extra : new String[] { ",\"amount\":1", ",\"totalAmount\":1", ",\"currency\":\"USD\"", ",\"status\":\"SUCCEEDED\"",
				",\"patientId\":\"" + UUID.randomUUID() + "\"", ",\"payerUserId\":\"" + UUID.randomUUID() + "\"" }) {
			mvc.perform(json(as(post("/api/v1/payments/intents"), patient), "{\"appointmentId\":\"" + appointment + "\"" + extra + "}")
					.header("Idempotency-Key", key())).andExpect(status().isBadRequest());
		}
		for (String bad : new String[] { "{}", "{\"appointmentId\":\"not-an-id\"}", "{\"appointmentId\":null}", "[]", "" }) {
			mvc.perform(json(as(post("/api/v1/payments/intents"), patient), bad).header("Idempotency-Key", key()))
					.andExpect(status().isBadRequest());
		}
		assertThat(jdbc.queryForObject("select count(*) from payments.payment_intents where appointment_id = ?::uuid", Long.class,
				appointment)).isZero();
	}

	@Test
	void everyPaymentRouteRefusesAnonymousCallers() throws Exception {
		mvc.perform(post("/api/v1/payments/intents").contentType("application/json").content("{}")).andExpect(status().isUnauthorized());
		mvc.perform(get("/api/v1/payments/" + UUID.randomUUID())).andExpect(status().isUnauthorized());
		// only the callback route is open, and only for POST
		mvc.perform(get("/api/v1/webhooks/payments/sandbox")).andExpect(status().isUnauthorized());
	}

	@Test
	void errorsDoNotRevealOtherPeoplesPayments() throws Exception {
		Clinic c = clinic();
		String patient = patient();
		String payment = openPayment(patient, awaitingPayment(c, patient, 4_000));
		String other = patient();
		String theirs = readPayment(other, payment).andExpect(status().isNotFound()).andReturn().getResponse().getContentAsString();
		String missing = readPayment(other, UUID.randomUUID().toString()).andExpect(status().isNotFound()).andReturn().getResponse()
				.getContentAsString();
		assertThat(theirs.replaceAll("[0-9a-f-]{36}", "ID")).isEqualTo(missing.replaceAll("[0-9a-f-]{36}", "ID"));
		assertThat(theirs).doesNotContain(merchantReference(payment));
	}
}
