package tz.healthcare.modules.payment;

import static org.assertj.core.api.Assertions.assertThat;
import static org.springframework.test.web.servlet.request.MockMvcRequestBuilders.post;
import static org.springframework.test.web.servlet.result.MockMvcResultMatchers.status;

import java.time.Instant;

import org.junit.jupiter.api.Test;
import org.springframework.test.context.TestPropertySource;

import tz.healthcare.modules.appointment.AppointmentTestBase;

/** With the sandbox off, which is the default, there is no provider: callbacks are not found and no payment can be opened. */
@TestPropertySource(properties = { "afya.rate-limit.enabled=false", "afya.payments.sandbox.enabled=false" })
class PaymentsOffIT extends AppointmentTestBase {

	@org.springframework.beans.factory.annotation.Autowired
	tz.healthcare.modules.payment.application.service.StatementService statementService;

	@org.springframework.beans.factory.annotation.Autowired
	tz.healthcare.modules.payment.application.service.AutoRefundRunner autoRefunds;

	@Test
	void theWebhookIsOffWhenTheSandboxIsOff() throws Exception {
		String body = "{\"eventId\":\"evt_12345678\",\"merchantReference\":\"AFY123456789\",\"status\":\"SUCCEEDED\",\"amount\":1,\"currency\":\"TZS\"}";
		mvc.perform(post("/api/v1/webhooks/payments/sandbox").contentType("application/json").content(body)
				.header("X-Afya-Signature", "t=" + Instant.now().getEpochSecond() + ",v1=" + "0".repeat(64))).andExpect(status().isNotFound());
	}

	@Test
	void noRefundOrStatementWorkHappensWithoutAProvider() throws Exception {
		assertThat(statementService.catchUp()).isZero();
		assertThat(autoRefunds.run()).isZero();
		assertThat(jdbc.queryForObject("select count(*) from payments.provider_statements", Long.class)).isZero();
		String body = "{\"eventId\":\"evt_12345678\",\"type\":\"REFUND\",\"merchantReference\":\"AFR123456789\",\"status\":\"SUCCEEDED\",\"amount\":1,\"currency\":\"TZS\"}";
		mvc.perform(post("/api/v1/webhooks/payments/sandbox").contentType("application/json").content(body)
				.header("X-Afya-Signature", "t=" + Instant.now().getEpochSecond() + ",v1=" + "0".repeat(64))).andExpect(status().isNotFound());
	}

	@Test
	void noPaymentCanBeOpenedWithoutAProvider() throws Exception {
		Clinic c = clinic();
		String patient = patient();
		String slot = read(mvc.perform(json(as(post("/api/v1/professionals/me/availability"), c.nurse()),
				"{\"facilityId\":\"%s\",\"family\":\"NURSING\",\"mode\":\"FACILITY\",\"startsAt\":\"%s\",\"endsAt\":\"%s\",\"slotMinutes\":30,\"serviceAmount\":9000}"
						.formatted(c.facility(), in(300), in(330)))).andExpect(status().isCreated()), "$[0].id");
		String id = read(mvc.perform(json(as(post("/api/v1/appointments"), patient), "{\"slotId\":\"" + slot + "\",\"acknowledgedTotalAmount\":9000}")
				.header("Idempotency-Key", key())).andExpect(status().isCreated()), "$.id");
		mvc.perform(json(as(post("/api/v1/appointments/" + id + "/decision"), c.nurse()), "{\"decision\":\"ACCEPT\"}")).andExpect(status().isOk());
		mvc.perform(json(as(post("/api/v1/payments/intents"), patient), "{\"appointmentId\":\"" + id + "\"}").header("Idempotency-Key", key()))
				.andExpect(status().isUnprocessableContent());
		assertThat(jdbc.queryForObject("select count(*) from payments.payment_intents", Long.class)).isZero();
	}
}
