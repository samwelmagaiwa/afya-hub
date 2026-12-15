package tz.healthcare.modules.payment;

import static org.springframework.test.web.servlet.request.MockMvcRequestBuilders.get;
import static org.springframework.test.web.servlet.request.MockMvcRequestBuilders.post;
import static org.springframework.test.web.servlet.result.MockMvcResultMatchers.status;

import java.time.Instant;

import org.springframework.beans.factory.annotation.Autowired;
import org.springframework.test.web.servlet.ResultActions;

import tz.healthcare.modules.payment.application.service.AutoRefundRunner;
import tz.healthcare.modules.payment.application.service.StatementService;
import tz.healthcare.shared.security.Role;

/** Set-up for the refund, dispute and statement tests: a paid appointment, the staff, and the provider's side of refunds and disputes. */
public abstract class RefundTestBase extends PaymentTestBase {

	@Autowired
	protected AutoRefundRunner autoRefunds;

	@Autowired
	protected StatementService statementService;

	/** A payment that succeeded for an appointment that is now confirmed. */
	protected record Paid(Clinic clinic, String patient, String appointment, String payment, long amount) {
	}

	protected Paid paid(long amount) throws Exception {
		Clinic c = clinic();
		String patient = patient();
		String appointment = awaitingPayment(c, patient, amount);
		String payment = openPayment(patient, appointment);
		providerPays(payment, amount).andExpect(status().isOk());
		return new Paid(c, patient, appointment, payment, amount);
	}

	protected String support() throws Exception {
		String sub = newSubject();
		grant(sub, Role.SUPPORT_AGENT);
		return sub;
	}

	protected String admin() throws Exception {
		String sub = newSubject();
		grant(sub, Role.PLATFORM_ADMIN);
		return sub;
	}

	// ---- staff routes ----

	protected ResultActions requestRefund(String sub, String payment, Object amount, String reason, String note, String key) throws Exception {
		String body = "{\"amount\":" + amount + ",\"reason\":" + quote(reason) + ",\"note\":" + quote(note) + "}";
		var request = json(as(post("/api/v1/admin/payments/" + payment + "/refunds"), sub), body);
		return mvc.perform(key == null ? request : request.header("Idempotency-Key", key));
	}

	/** A manual refund request that the system accepts; returns its id. */
	protected String requested(String support, String payment, long amount) throws Exception {
		return read(requestRefund(support, payment, amount, "GOODWILL", "Agreed with the patient", key()).andExpect(status().isCreated()), "$.id");
	}

	protected ResultActions decideRefund(String sub, String refund, String decision, String note) throws Exception {
		String body = "{\"decision\":\"" + decision + "\"" + (note == null ? "" : ",\"note\":" + quote(note)) + "}";
		return mvc.perform(json(as(post("/api/v1/admin/refunds/" + refund + "/decision"), sub), body));
	}

	/** Requested and approved: the refund is now with the provider. Returns its id. */
	protected String submittedRefund(String support, String admin, String payment, long amount) throws Exception {
		String id = requested(support, payment, amount);
		decideRefund(admin, id, "APPROVE", null).andExpect(status().isOk());
		return id;
	}

	protected ResultActions adminGet(String sub, String path) throws Exception {
		return mvc.perform(as(get("/api/v1/admin" + path), sub));
	}

	protected void cancel(Paid p) throws Exception {
		mvc.perform(as(post("/api/v1/appointments/" + p.appointment() + "/cancel"), p.patient())).andExpect(status().isOk());
	}

	/** The system's own part: flag what cannot use its payment, then refund it. Returns the refunds started. */
	protected int sweepAndRefund() {
		reconciliation.sweep();
		return autoRefunds.run();
	}

	// ---- the provider's side ----

	protected String merchantRefundReference(String refund) {
		return jdbc.queryForObject("select merchant_refund_reference from payments.refunds where id = ?::uuid", String.class, refund);
	}

	protected void providerRefundSays(String refund, String state) {
		jdbc.update("update payments.sandbox_refunds set state = ?, settled_at = case when ? = 'SUCCEEDED' then now() else settled_at end "
				+ "where provider_refund_reference = (select provider_refund_reference from payments.refunds where id = ?::uuid)",
				state, state, refund);
	}

	protected ResultActions refundCallback(String refund, long amount, String claimed) throws Exception {
		return signedCallback("{\"eventId\":\"" + newEventId() + "\",\"type\":\"REFUND\",\"merchantReference\":\""
				+ merchantRefundReference(refund) + "\",\"status\":\"" + claimed + "\",\"amount\":" + amount + ",\"currency\":\"TZS\"}");
	}

	/** The provider completes the refund and says so. */
	protected void refundDone(String refund, long amount) throws Exception {
		providerRefundSays(refund, "SUCCEEDED");
		refundCallback(refund, amount, "SUCCEEDED").andExpect(status().isOk());
	}

	protected String refundStatus(String refund) {
		return jdbc.queryForObject("select status from payments.refunds where id = ?::uuid", String.class, refund);
	}

	protected long refundCount(String payment) {
		return jdbc.queryForObject("select count(*) from payments.refunds where intent_id = ?::uuid", Long.class, payment);
	}

	protected long activeRefunded(String payment) {
		return jdbc.queryForObject("select coalesce(sum(amount),0) from payments.refunds where intent_id = ?::uuid "
				+ "and status in ('REQUESTED','APPROVED','SUBMITTED','SUCCEEDED')", Long.class, payment);
	}

	protected long providerRefunds(String payment) {
		return jdbc.queryForObject("select count(*) from payments.sandbox_refunds where provider_reference = "
				+ "(select provider_reference from payments.payment_intents where id = ?::uuid)", Long.class, payment);
	}

	/** The provider reports a dispute on a payment and the callback arrives. {@code state} is what its books say. */
	protected ResultActions dispute(String payment, String disputeId, long amount, String state, String claimed) throws Exception {
		jdbc.update("insert into payments.sandbox_disputes (provider_dispute_id, provider_reference, amount, currency, state, opened_at, closed_at) "
				+ "select ?, provider_reference, ?, 'TZS', ?, now(), case when ? = 'OPEN' then null else now() end "
				+ "from payments.payment_intents where id = ?::uuid on conflict (provider_dispute_id) do update set state = excluded.state, "
				+ "closed_at = excluded.closed_at", disputeId, amount, state, state, payment);
		return disputeCallback(payment, disputeId, amount, claimed);
	}

	protected ResultActions disputeCallback(String payment, String disputeId, long amount, String claimed) throws Exception {
		return signedCallback("{\"eventId\":\"" + newEventId() + "\",\"type\":\"DISPUTE\",\"merchantReference\":\"" + merchantReference(payment)
				+ "\",\"referenceId\":\"" + disputeId + "\",\"status\":\"" + claimed + "\",\"amount\":" + amount + ",\"currency\":\"TZS\"}");
	}

	protected static String newDisputeId() {
		return "dsp_" + java.util.UUID.randomUUID().toString().replace("-", "");
	}

	protected String disputeStatus(String disputeId) {
		return jdbc.queryForObject("select status from payments.disputes where provider_dispute_id = ?", String.class, disputeId);
	}

	protected long ledgerSum(String payment, String column, String account) {
		return jdbc.queryForObject("select coalesce(sum(" + column + "),0) from payments.ledger_entries where intent_id = ?::uuid "
				+ "and account_code = ?", Long.class, payment, account);
	}

	private static String quote(String text) {
		return text == null ? "null" : "\"" + text.replace("\\", "\\\\").replace("\"", "\\\"") + "\"";
	}

	protected static Instant at(String iso) {
		return Instant.parse(iso);
	}
}
