package tz.healthcare.modules.payment;

import static org.springframework.test.web.servlet.request.MockMvcRequestBuilders.get;
import static org.springframework.test.web.servlet.request.MockMvcRequestBuilders.post;
import static org.springframework.test.web.servlet.result.MockMvcResultMatchers.status;

import java.nio.charset.StandardCharsets;
import java.time.Instant;
import java.util.HexFormat;
import java.util.UUID;

import javax.crypto.Mac;
import javax.crypto.spec.SecretKeySpec;

import org.springframework.beans.factory.annotation.Autowired;
import org.springframework.http.MediaType;
import org.springframework.test.context.DynamicPropertyRegistry;
import org.springframework.test.context.DynamicPropertySource;
import org.springframework.test.context.TestPropertySource;
import org.springframework.test.web.servlet.ResultActions;

import tz.healthcare.modules.appointment.AppointmentTestBase;
import tz.healthcare.modules.payment.application.service.PaymentReconciliationService;

/**
 * Set-up for the payment tests: a priced slot, a booking and an acceptance that leaves an appointment waiting for payment,
 * and the provider's side (the sandbox's books and its signed callbacks). The sandbox is on here and nowhere else.
 */
// The limiter is off so many requests from one test user reach the rules under test; PaymentLimitsIT proves the limits.
@TestPropertySource(properties = "afya.rate-limit.enabled=false")
public abstract class PaymentTestBase extends AppointmentTestBase {

	/** Made fresh on every run, so no secret-shaped text sits in the source. */
	protected static final String SECRET = UUID.randomUUID() + "." + UUID.randomUUID();

	@DynamicPropertySource
	static void sandbox(DynamicPropertyRegistry registry) {
		registry.add("afya.payments.sandbox.enabled", () -> "true");
		registry.add("afya.payments.sandbox.webhook-secret", () -> SECRET);
	}

	@Autowired
	protected PaymentReconciliationService reconciliation;

	private int made = 0;

	/** Publishes one 30-minute slot at the facility with this service price and returns its id. */
	protected String pricedSlot(Clinic c, long startMinutes, long service) throws Exception {
		return read(mvc.perform(json(as(post("/api/v1/professionals/me/availability"), c.nurse()),
				"{\"facilityId\":\"%s\",\"family\":\"NURSING\",\"mode\":\"FACILITY\",\"startsAt\":\"%s\",\"endsAt\":\"%s\",\"slotMinutes\":30,\"serviceAmount\":%d}"
						.formatted(c.facility(), in(startMinutes), in(startMinutes + 30), service)))
				.andExpect(status().isCreated()), "$[0].id");
	}

	protected ResultActions bookWithTotal(String patientSub, String slot, Long total) throws Exception {
		String body = "{\"slotId\":\"" + slot + "\"" + (total == null ? "" : ",\"acknowledgedTotalAmount\":" + total) + "}";
		return mvc.perform(json(as(post("/api/v1/appointments"), patientSub), body).header("Idempotency-Key", key()));
	}

	protected ResultActions decide(String sub, String appointment, String decision) throws Exception {
		return mvc.perform(json(as(post("/api/v1/appointments/" + appointment + "/decision"), sub),
				"{\"decision\":\"" + decision + "\"}"));
	}

	/** A booked, priced appointment the provider has not answered yet. */
	protected String pricedBooking(Clinic c, String patientSub, long service) throws Exception {
		String slot = pricedSlot(c, 300L + 40L * made++, service);
		return read(bookWithTotal(patientSub, slot, service).andExpect(status().isCreated()), "$.id");
	}

	/** A priced appointment the provider accepted: it now waits for payment. */
	protected String awaitingPayment(Clinic c, String patientSub, long service) throws Exception {
		String id = pricedBooking(c, patientSub, service);
		decide(c.nurse(), id, "ACCEPT").andExpect(status().isOk());
		return id;
	}

	protected ResultActions intent(String sub, String appointment, String key) throws Exception {
		return mvc.perform(json(as(post("/api/v1/payments/intents"), sub), "{\"appointmentId\":\"" + appointment + "\"}")
				.header("Idempotency-Key", key));
	}

	/** Opens a payment and returns its id. */
	protected String openPayment(String sub, String appointment) throws Exception {
		return read(intent(sub, appointment, key()).andExpect(status().isCreated()), "$.id");
	}

	protected ResultActions readPayment(String sub, String payment) throws Exception {
		return mvc.perform(as(get("/api/v1/payments/" + payment), sub));
	}

	protected String merchantReference(String payment) {
		return jdbc.queryForObject("select merchant_reference from payments.payment_intents where id = ?::uuid", String.class, payment);
	}

	protected String paymentStatus(String payment) {
		return jdbc.queryForObject("select status from payments.payment_intents where id = ?::uuid", String.class, payment);
	}

	protected String followUp(String payment) {
		return jdbc.queryForObject("select follow_up from payments.payment_intents where id = ?::uuid", String.class, payment);
	}

	protected long ledgerRows(String payment) {
		return jdbc.queryForObject("select count(*) from payments.ledger_entries where intent_id = ?::uuid", Long.class, payment);
	}

	/** What the provider holds for a charge: PENDING, SUCCEEDED or FAILED. Set to play the provider's part. */
	protected void providerSays(String payment, String state) {
		jdbc.update("update payments.sandbox_charges set state = ?, settled_at = case when ? = 'SUCCEEDED' then now() else settled_at end "
				+ "where provider_reference = "
				+ "(select provider_reference from payments.payment_intents where id = ?::uuid)", state, state, payment);
	}

	protected static String eventBody(String eventId, String merchantReference, String status, long amount, String currency) {
		return "{\"eventId\":\"%s\",\"merchantReference\":\"%s\",\"status\":\"%s\",\"amount\":%d,\"currency\":\"%s\"}"
				.formatted(eventId, merchantReference, status, amount, currency);
	}

	protected static String newEventId() {
		return "evt_" + UUID.randomUUID().toString().replace("-", "");
	}

	/** The provider's signature over the body at this time, built here and not by the code under test. */
	protected static String sign(String secret, long seconds, String body) {
		try {
			Mac mac = Mac.getInstance("HmacSHA256");
			mac.init(new SecretKeySpec(secret.getBytes(StandardCharsets.UTF_8), "HmacSHA256"));
			mac.update((seconds + ".").getBytes(StandardCharsets.UTF_8));
			return "t=" + seconds + ",v1=" + HexFormat.of().formatHex(mac.doFinal(body.getBytes(StandardCharsets.UTF_8)));
		}
		catch (java.security.GeneralSecurityException ex) {
			throw new IllegalStateException(ex);
		}
	}

	protected ResultActions callback(String provider, String signature, String body) throws Exception {
		var request = post("/api/v1/webhooks/payments/" + provider).contentType(MediaType.APPLICATION_JSON).content(body);
		if (signature != null) {
			request = request.header("X-Afya-Signature", signature);
		}
		return mvc.perform(request);
	}

	protected ResultActions signedCallback(String body) throws Exception {
		return callback("sandbox", sign(SECRET, Instant.now().getEpochSecond(), body), body);
	}

	/** The provider reports success: it records it in its books and sends the signed callback. */
	protected ResultActions providerPays(String payment, long amount) throws Exception {
		providerSays(payment, "SUCCEEDED");
		return signedCallback(eventBody(newEventId(), merchantReference(payment), "SUCCEEDED", amount, "TZS"));
	}

	protected long total(String appointment) {
		return jdbc.queryForObject("select price_service + price_travel + price_consumables from appointments.appointments "
				+ "where id = ?::uuid", Long.class, appointment);
	}
}
