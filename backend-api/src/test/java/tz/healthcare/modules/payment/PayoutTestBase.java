package tz.healthcare.modules.payment;

import static org.springframework.test.web.servlet.request.MockMvcRequestBuilders.delete;
import static org.springframework.test.web.servlet.request.MockMvcRequestBuilders.get;
import static org.springframework.test.web.servlet.request.MockMvcRequestBuilders.post;
import static org.springframework.test.web.servlet.request.MockMvcRequestBuilders.put;
import static org.springframework.test.web.servlet.result.MockMvcResultMatchers.status;

import java.util.concurrent.ThreadLocalRandom;

import org.springframework.beans.factory.annotation.Autowired;
import org.springframework.test.web.servlet.ResultActions;

import tz.healthcare.modules.payment.application.service.PayoutAccountService;
import tz.healthcare.modules.payment.application.service.PayoutNotificationRelay;

/** Set-up for the payout tests: earnings that have been seasoned, a professional's destination, and the provider's side of payouts. */
public abstract class PayoutTestBase extends RefundTestBase {

	private int visits = 0;

	@Autowired
	protected PayoutAccountService payoutAccounts;

	@Autowired
	protected PayoutNotificationRelay payoutNotifications;

	/** A random Tanzanian mobile number in the form a person types it. */
	protected static String newNumber() {
		return "07" + (1 + ThreadLocalRandom.current().nextInt(2)) + String.format("%07d", ThreadLocalRandom.current().nextInt(10_000_000));
	}

	/** A paid, completed visit whose completion was this many days ago. Returns the payment id. */
	protected String earn(Clinic c, long amount, int completedDaysAgo) throws Exception {
		String patient = patient();
		String appointment = awaitingPayment(c, patient, amount);
		String payment = openPayment(patient, appointment);
		providerPays(payment, amount).andExpect(status().isOk());
		// Each visit gets its own hour in the past, so a professional's visits never overlap.
		int back = 90 + 60 * visits++;
		jdbc.update("update appointments.slots set starts_at = now() - make_interval(mins => ?), ends_at = now() - make_interval(mins => ?) "
				+ "where id = (select slot_id from appointments.appointments where id = ?::uuid)", back, back - 30, appointment);
		jdbc.update("update appointments.appointments set starts_at = now() - make_interval(mins => ?), ends_at = now() - make_interval(mins => ?) "
				+ "where id = ?::uuid", back, back - 30, appointment);
		mvc.perform(json(as(post("/api/v1/appointments/" + appointment + "/outcome"), c.nurse()), "{\"outcome\":\"COMPLETED\"}"))
				.andExpect(status().isOk());
		reconciliation.sweep();
		// Leave no appointment notifications behind: the relay delivers 100 at a time, and other tests deliver once and
		// expect their own entries to be in that first batch.
		while (relay.deliverPending() > 0) {
			// keep going until the outbox is empty
		}
		jdbc.update("update payments.payment_intents set service_completed_at = now() - make_interval(days => ?) where id = ?::uuid",
				completedDaysAgo, payment);
		return payment;
	}

	/** Sets a number and lets its waiting time pass, so it is the active destination. */
	protected void activeDestination(String professional, String number) throws Exception {
		setDestination(professional, number).andExpect(status().isOk());
		makeDue(professional);
		mvc.perform(as(get("/api/v1/payouts/account"), professional)).andExpect(status().isOk());
	}

	/** Moves a waiting change's date into the past, as if the wait is over. */
	protected void makeDue(String professional) throws Exception {
		jdbc.update("update payments.payout_accounts set pending_effective_at = now() - interval '1 minute' where user_id = ?::uuid",
				userId(professional).toString());
	}

	// ---- the professional's routes ----

	protected ResultActions setDestination(String sub, String number) throws Exception {
		return mvc.perform(json(as(put("/api/v1/payouts/account"), sub), "{\"phoneNumber\":\"" + number + "\"}"));
	}

	protected ResultActions cancelDestinationChange(String sub) throws Exception {
		return mvc.perform(as(delete("/api/v1/payouts/account/pending"), sub));
	}

	protected ResultActions account(String sub) throws Exception {
		return mvc.perform(as(get("/api/v1/payouts/account"), sub));
	}

	protected ResultActions balance(String sub) throws Exception {
		return mvc.perform(as(get("/api/v1/payouts/balance"), sub));
	}

	protected ResultActions requestPayout(String sub, Object amount, String key) throws Exception {
		var request = json(as(post("/api/v1/payouts"), sub), "{\"amount\":" + amount + "}");
		return mvc.perform(key == null ? request : request.header("Idempotency-Key", key));
	}

	/** A payout request that is accepted; returns its id. */
	protected String requested(String sub, long amount) throws Exception {
		return read(requestPayout(sub, amount, key()).andExpect(status().isCreated()), "$.id");
	}

	protected ResultActions cancelPayout(String sub, String payout) throws Exception {
		return mvc.perform(as(post("/api/v1/payouts/" + payout + "/cancel"), sub));
	}

	// ---- staff routes ----

	protected ResultActions reviewPayout(String staff, String payout, String decision, String note) throws Exception {
		return mvc.perform(json(as(post("/api/v1/admin/payouts/" + payout + "/review"), staff),
				"{\"decision\":\"" + decision + "\"" + (note == null ? "" : ",\"note\":\"" + note + "\"") + "}"));
	}

	protected ResultActions decidePayout(String staff, String payout, String decision, String note) throws Exception {
		return mvc.perform(json(as(post("/api/v1/admin/payouts/" + payout + "/decision"), staff),
				"{\"decision\":\"" + decision + "\"" + (note == null ? "" : ",\"note\":\"" + note + "\"") + "}"));
	}

	/** Requested, reviewed and approved: the payout is now with the provider. Returns its id. */
	protected String submittedPayout(String professional, String support, String admin, long amount) throws Exception {
		String id = requested(professional, amount);
		reviewPayout(support, id, "RECOMMEND", null).andExpect(status().isOk());
		decidePayout(admin, id, "APPROVE", null).andExpect(status().isOk());
		return id;
	}

	// ---- the provider's side ----

	protected String merchantPayoutReference(String payout) {
		return jdbc.queryForObject("select merchant_payout_reference from payments.payouts where id = ?::uuid", String.class, payout);
	}

	protected void providerPayoutSays(String payout, String state) {
		jdbc.update("update payments.sandbox_payouts set state = ?, settled_at = case when ? = 'SUCCEEDED' then now() else settled_at end "
				+ "where provider_payout_reference = (select provider_payout_reference from payments.payouts where id = ?::uuid)",
				state, state, payout);
	}

	protected ResultActions payoutCallback(String payout, long amount, String claimed) throws Exception {
		return signedCallback("{\"eventId\":\"" + newEventId() + "\",\"type\":\"PAYOUT\",\"merchantReference\":\""
				+ merchantPayoutReference(payout) + "\",\"status\":\"" + claimed + "\",\"amount\":" + amount + ",\"currency\":\"TZS\"}");
	}

	/** The provider completes the payout and says so. */
	protected void payoutDone(String payout, long amount) throws Exception {
		providerPayoutSays(payout, "SUCCEEDED");
		payoutCallback(payout, amount, "SUCCEEDED").andExpect(status().isOk());
	}

	protected String payoutStatus(String payout) {
		return jdbc.queryForObject("select status from payments.payouts where id = ?::uuid", String.class, payout);
	}

	protected long payoutCount(String professionalSub) throws Exception {
		return jdbc.queryForObject("select count(*) from payments.payouts where requested_by = ?::uuid", Long.class,
				userId(professionalSub).toString());
	}

	protected long payoutLedger(String payout, String column, String account) {
		return jdbc.queryForObject("select coalesce(sum(" + column + "),0) from payments.ledger_entries where payout_id = ?::uuid "
				+ "and account_code = ?", Long.class, payout, account);
	}
}
