package tz.healthcare.modules.payment;

import static org.assertj.core.api.Assertions.assertThat;
import static org.springframework.test.web.servlet.request.MockMvcRequestBuilders.post;
import static org.springframework.test.web.servlet.result.MockMvcResultMatchers.jsonPath;
import static org.springframework.test.web.servlet.result.MockMvcResultMatchers.status;

import java.util.ArrayList;
import java.util.HashSet;
import java.util.List;
import java.util.Set;
import java.util.UUID;
import java.util.concurrent.CountDownLatch;
import java.util.concurrent.ExecutorService;
import java.util.concurrent.Executors;
import java.util.concurrent.Future;

import org.junit.jupiter.api.Test;

/** Opening a payment: the stored price, one live intent, and only while the appointment waits (threat model P5 to P8). */
class PaymentIntentIT extends PaymentTestBase {

	@Test
	void anIntentUsesTheStoredPrice() throws Exception {
		Clinic c = clinic();
		String patient = patient();
		String appointment = awaitingPayment(c, patient, 32_000);
		String body = intent(patient, appointment, key()).andExpect(status().isCreated())
				.andExpect(jsonPath("$.status").value("PENDING")).andExpect(jsonPath("$.amounts.totalAmount").value(32_000))
				.andExpect(jsonPath("$.amounts.serviceAmount").value(32_000)).andExpect(jsonPath("$.amounts.currency").value("TZS"))
				.andExpect(jsonPath("$.appointmentId").value(appointment)).andExpect(jsonPath("$.provider").value("SANDBOX"))
				.andReturn().getResponse().getContentAsString();
		assertThat(body).containsPattern("\"invoiceNumber\":\"INV-\\d{4}-\\d{7}\"").containsPattern("\"paymentReference\":\"sbx_[0-9a-f]{32}\"");
		assertThat(body).doesNotContain("payerUserId").doesNotContain("patientId").doesNotContain("professionalId");
		assertThat(jdbc.queryForObject("select expires_at <= (select payment_due_at from appointments.appointments where id = ?::uuid) "
				+ "from payments.payment_intents where appointment_id = ?::uuid", Boolean.class, appointment, appointment)).isTrue();
	}

	@Test
	void oneLiveIntentPerAppointment() throws Exception {
		Clinic c = clinic();
		String patient = patient();
		String appointment = awaitingPayment(c, patient, 12_000);
		String key = key();
		String first = read(intent(patient, appointment, key).andExpect(status().isCreated()), "$.id");
		// a retry with the same key, and a request with another key, both return the live intent
		assertThat(read(intent(patient, appointment, key).andExpect(status().isCreated()), "$.id")).isEqualTo(first);
		assertThat(read(intent(patient, appointment, key()).andExpect(status().isCreated()), "$.id")).isEqualTo(first);
		assertThat(jdbc.queryForObject("select count(*) from payments.payment_intents where appointment_id = ?::uuid", Long.class,
				appointment)).isEqualTo(1L);
	}

	@Test
	void parallelRequestsOpenOneCharge() throws Exception {
		Clinic c = clinic();
		String patient = patient();
		String appointment = awaitingPayment(c, patient, 12_000);
		ExecutorService pool = Executors.newFixedThreadPool(4);
		CountDownLatch go = new CountDownLatch(1);
		List<Future<String>> results = new ArrayList<>();
		for (int i = 0; i < 4; i++) {
			results.add(pool.submit(() -> {
				go.await();
				return intent(patient, appointment, key()).andReturn().getResponse().getContentAsString();
			}));
		}
		go.countDown();
		Set<String> ids = new HashSet<>();
		for (Future<String> f : results) {
			String body = f.get();
			assertThat(body).contains("\"status\":\"PENDING\"");
			ids.add(body.replaceAll(".*\"id\":\"([0-9a-f-]{36})\".*", "$1"));
		}
		pool.shutdown();
		assertThat(ids).hasSize(1);
		assertThat(jdbc.queryForObject("select count(*) from payments.payment_intents where appointment_id = ?::uuid", Long.class,
				appointment)).isEqualTo(1L);
		assertThat(jdbc.queryForObject("select count(*) from payments.sandbox_charges where merchant_reference in "
				+ "(select merchant_reference from payments.payment_intents where appointment_id = ?::uuid)", Long.class,
				appointment)).isEqualTo(1L);
	}

	@Test
	void onlyWhileAwaitingPayment() throws Exception {
		Clinic c = clinic();
		String patient = patient();
		// not yet accepted
		String requested = pricedBooking(c, patient, 9_000);
		intent(patient, requested, key()).andExpect(status().isUnprocessableContent());
		// cancelled before paying
		Clinic d = clinic();
		String cancelled = awaitingPayment(d, patient, 9_000);
		mvc.perform(as(post("/api/v1/appointments/" + cancelled + "/cancel"), patient)).andExpect(status().isOk());
		intent(patient, cancelled, key()).andExpect(status().isUnprocessableContent());
		// a free appointment has nothing to pay
		Clinic e = clinic();
		String free = booked(patient, oneSlot(e, 1_200));
		decide(e.nurse(), free, "ACCEPT").andExpect(status().isOk());
		intent(patient, free, key()).andExpect(status().isUnprocessableContent());
		// past the due time
		Clinic f = clinic();
		String late = awaitingPayment(f, patient, 9_000);
		jdbc.update("update appointments.appointments set payment_due_at = now() - interval '1 minute' where id = ?::uuid", late);
		intent(patient, late, key()).andExpect(status().isUnprocessableContent());
		// already paid
		Clinic g = clinic();
		String paid = awaitingPayment(g, patient, 9_000);
		String payment = openPayment(patient, paid);
		providerPays(payment, 9_000).andExpect(status().isOk());
		assertThat(statusOf(paid)).isEqualTo("CONFIRMED");
		intent(patient, paid, key()).andExpect(status().isUnprocessableContent());
		intent(patient, UUID.randomUUID().toString(), key()).andExpect(status().isNotFound());
	}

	@Test
	void theKeyIsRequired_andBoundToTheRequest() throws Exception {
		Clinic c = clinic();
		String patient = patient();
		String one = awaitingPayment(c, patient, 5_000);
		Clinic d = clinic();
		String two = awaitingPayment(d, patient, 5_000);
		mvc.perform(json(as(post("/api/v1/payments/intents"), patient), "{\"appointmentId\":\"" + one + "\"}"))
				.andExpect(status().isUnprocessableContent());
		String key = key();
		intent(patient, one, key).andExpect(status().isCreated());
		intent(patient, two, key).andExpect(status().isUnprocessableContent());
		intent(patient, one, "short").andExpect(status().isUnprocessableContent());
	}

	@Test
	void aNewIntentCanBeOpenedAfterTheLastOneExpires() throws Exception {
		Clinic c = clinic();
		String patient = patient();
		String appointment = awaitingPayment(c, patient, 7_000);
		String first = openPayment(patient, appointment);
		jdbc.update("update payments.payment_intents set expires_at = now() - interval '1 minute' where id = ?::uuid", first);
		reconciliation.sweep();
		assertThat(paymentStatus(first)).isEqualTo("EXPIRED");
		String second = openPayment(patient, appointment);
		assertThat(second).isNotEqualTo(first);
		assertThat(paymentStatus(second)).isEqualTo("PENDING");
	}
}
