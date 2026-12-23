package tz.healthcare.modules.payment;

import static org.assertj.core.api.Assertions.assertThat;
import static org.springframework.test.web.servlet.request.MockMvcRequestBuilders.post;
import static org.springframework.test.web.servlet.result.MockMvcResultMatchers.jsonPath;
import static org.springframework.test.web.servlet.result.MockMvcResultMatchers.status;

import java.time.LocalDate;
import java.util.List;
import java.util.UUID;
import java.util.concurrent.ThreadLocalRandom;

import org.junit.jupiter.api.Test;

/**
 * The provider's daily statement against the platform's books (threat model R8). Each test uses its own far-future day so
 * it never meets another test's statement, and marks the payments of other tests as already matched so they raise nothing.
 */
class StatementReconciliationIT extends PayoutTestBase {

	private static final String PROVIDER = "SANDBOX";

	private LocalDate day() {
		return LocalDate.of(2100, 1, 1).plusDays(ThreadLocalRandom.current().nextInt(0, 30_000));
	}

	private void settleOn(String payment, LocalDate day) {
		jdbc.update("update payments.sandbox_charges set settled_at = ?::timestamptz where provider_reference = "
				+ "(select provider_reference from payments.payment_intents where id = ?::uuid)", day + "T12:00:00Z", payment);
	}

	private void quiet(String... mine) {
		jdbc.update("update payments.payment_intents set statement_matched_at = now() where status = 'SUCCEEDED' and statement_matched_at is null "
				+ "and id::text <> all (?)", (Object) mine);
		jdbc.update("update payments.refunds set statement_matched_at = now() where status = 'SUCCEEDED' and statement_matched_at is null");
		jdbc.update("update payments.disputes set statement_matched_at = now() where status = 'LOST' and statement_matched_at is null");
		jdbc.update("update payments.payouts set statement_matched_at = now() where status = 'SUCCEEDED' and statement_matched_at is null");
	}

	private String providerReference(String payment) {
		return jdbc.queryForObject("select provider_reference from payments.payment_intents where id = ?::uuid", String.class, payment);
	}

	private List<String> exceptionsFor(String reference) {
		return jdbc.queryForList("select kind || '/' || item_kind from payments.reconciliation_exceptions where provider_reference = ? order by 1",
				String.class, reference);
	}

	private boolean matched(String table, String id) {
		return jdbc.queryForObject("select statement_matched_at is not null from payments." + table + " where id = ?::uuid", Boolean.class, id);
	}

	@Test
	void agreeingBooksRaiseNothing() throws Exception {
		LocalDate day = day();
		Paid p = paid(30_000);
		String refund = submittedRefund(support(), admin(), p.payment(), 10_000);
		refundDone(refund, 10_000);
		Paid lost = paid(20_000);
		String disputeId = newDisputeId();
		dispute(lost.payment(), disputeId, 20_000, "LOST", "LOST").andExpect(status().isOk());
		settleOn(p.payment(), day);
		settleOn(lost.payment(), day);
		jdbc.update("update payments.sandbox_refunds set settled_at = ?::timestamptz where provider_reference = ?", day + "T13:00:00Z", providerReference(p.payment()));
		jdbc.update("update payments.sandbox_disputes set closed_at = ?::timestamptz where provider_dispute_id = ?", day + "T14:00:00Z", disputeId);
		quiet(p.payment(), lost.payment());

		assertThat(statementService.processDay(PROVIDER, day)).isTrue();
		assertThat(matched("payment_intents", p.payment())).isTrue();
		assertThat(matched("payment_intents", lost.payment())).isTrue();
		assertThat(matched("refunds", refund)).isTrue();
		assertThat(jdbc.queryForObject("select statement_matched_at is not null from payments.disputes where provider_dispute_id = ?", Boolean.class, disputeId)).isTrue();
		assertThat(jdbc.queryForObject("select line_count from payments.provider_statements where provider = ? and statement_date = ?::date", Integer.class, PROVIDER, day.toString())).isEqualTo(4);
		assertThat(exceptionsFor(providerReference(p.payment()))).isEmpty();
		assertThat(exceptionsFor(providerReference(lost.payment()))).isEmpty();
		// the day is done: a second run changes nothing
		assertThat(statementService.processDay(PROVIDER, day)).isFalse();
		assertThat(jdbc.queryForObject("select count(*) from payments.provider_statements where provider = ? and statement_date = ?::date", Long.class, PROVIDER, day.toString())).isEqualTo(1L);
		// unknown providers have no statement
		assertThat(statementService.processDay("nobody", day)).isFalse();
	}

	@Test
	void differencesGoToTheExceptionsQueueAndAPersonResolvesThem() throws Exception {
		LocalDate day = day();
		Paid amount = paid(30_000);
		Paid missing = paid(25_000);
		Clinic c = clinic();
		String patient = patient();
		String notPaid = openPayment(patient, awaitingPayment(c, patient, 15_000));
		String unknown = "sbc_unknown_" + UUID.randomUUID().toString().replace("-", "");
		settleOn(amount.payment(), day);
		jdbc.update("update payments.sandbox_charges set amount = amount + 1000 where provider_reference = ?", providerReference(amount.payment()));
		// the provider took the money for a payment the platform never saw succeed
		providerSays(notPaid, "SUCCEEDED");
		settleOn(notPaid, day);
		jdbc.update("insert into payments.sandbox_charges (provider_reference, merchant_reference, amount, currency, state, created_at, settled_at) "
				+ "values (?, 'UNKNOWNMERCHANTREF', 9000, 'TZS', 'SUCCEEDED', now(), ?::timestamptz)", unknown, day + "T10:00:00Z");
		// a payment the platform says succeeded, which the provider settled on another day
		settleOn(missing.payment(), day.minusDays(1));
		quiet(amount.payment(), missing.payment());

		assertThat(statementService.processDay(PROVIDER, day)).isTrue();
		assertThat(exceptionsFor(providerReference(amount.payment()))).containsExactly("AMOUNT_MISMATCH/CHARGE");
		assertThat(exceptionsFor(providerReference(notPaid))).containsExactly("STATE_MISMATCH/CHARGE");
		assertThat(exceptionsFor(unknown)).containsExactly("UNKNOWN_AT_PLATFORM/CHARGE");
		assertThat(exceptionsFor(providerReference(missing.payment()))).containsExactly("MISSING_AT_PROVIDER/CHARGE");
		assertThat(matched("payment_intents", amount.payment())).isFalse();
		assertThat(jdbc.queryForObject("select expected_amount || '/' || actual_amount from payments.reconciliation_exceptions where provider_reference = ?",
				String.class, providerReference(amount.payment()))).isEqualTo("30000/31000");

		// staff see them; only the administrator may resolve
		String support = support();
		String admin = admin();
		String id = jdbc.queryForObject("select id::text from payments.reconciliation_exceptions where provider_reference = ?", String.class, unknown);
		adminGet(support, "/reconciliation/exceptions?status=OPEN&limit=50").andExpect(status().isOk());
		adminGet(support, "/reconciliation/statements").andExpect(status().isOk()).andExpect(jsonPath("$.items[0].provider").value(PROVIDER));
		String path = "/api/v1/admin/reconciliation/exceptions/" + id + "/resolution";
		mvc.perform(json(as(post(path), support), "{\"note\":\"Checked\"}")).andExpect(status().isForbidden());
		for (String note : new String[] { "", "   ", "<b>x</b>", "x".repeat(201) }) {
			mvc.perform(json(as(post(path), admin), "{\"note\":\"" + note + "\"}")).andExpect(status().is4xxClientError());
		}
		mvc.perform(json(as(post(path), admin), "{\"note\":\"Checked with the provider\"}")).andExpect(status().isOk())
				.andExpect(jsonPath("$.status").value("RESOLVED")).andExpect(jsonPath("$.resolutionNote").value("Checked with the provider"));
		// the first resolution stands
		mvc.perform(json(as(post(path), admin()), "{\"note\":\"Someone else\"}")).andExpect(status().isOk())
				.andExpect(jsonPath("$.resolutionNote").value("Checked with the provider"));
		mvc.perform(json(as(post("/api/v1/admin/reconciliation/exceptions/" + UUID.randomUUID() + "/resolution"), admin), "{\"note\":\"x\"}"))
				.andExpect(status().isNotFound());
		// the statement is not pulled again, so the exceptions are not raised twice
		assertThat(statementService.processDay(PROVIDER, day)).isFalse();
		assertThat(exceptionsFor(unknown)).hasSize(1);
	}

	@Test
	void aRefundTheProviderNeverSettledIsFlagged() throws Exception {
		LocalDate day = day();
		Paid p = paid(30_000);
		String refund = submittedRefund(support(), admin(), p.payment(), 30_000);
		refundDone(refund, 30_000);
		// settled on the platform's side long before the statement day, but the provider's statement has no such line
		jdbc.update("update payments.sandbox_refunds set settled_at = ?::timestamptz where provider_reference = ?", day.minusDays(2) + "T12:00:00Z", providerReference(p.payment()));
		jdbc.update("update payments.refunds set settled_at = ?::timestamptz where id = ?::uuid", day.minusDays(1) + "T12:00:00Z", refund);
		settleOn(p.payment(), day);
		quiet(p.payment());
		jdbc.update("update payments.refunds set statement_matched_at = null where id = ?::uuid", refund);
		assertThat(statementService.processDay(PROVIDER, day)).isTrue();
		String reference = jdbc.queryForObject("select provider_refund_reference from payments.refunds where id = ?::uuid", String.class, refund);
		assertThat(exceptionsFor(reference)).containsExactly("MISSING_AT_PROVIDER/REFUND");
	}

	private void forgetStatements() {
		jdbc.execute("alter table payments.statement_lines disable trigger user");
		jdbc.execute("alter table payments.provider_statements disable trigger user");
		try {
			jdbc.update("delete from payments.statement_lines");
			jdbc.update("delete from payments.provider_statements");
		}
		finally {
			jdbc.execute("alter table payments.statement_lines enable trigger user");
			jdbc.execute("alter table payments.provider_statements enable trigger user");
		}
	}

	private void statementDone(LocalDate day) {
		jdbc.update("insert into payments.provider_statements (id, provider, statement_date, fetched_at, line_count) values (gen_random_uuid(), ?, ?::date, now(), 0)",
				PROVIDER, day.toString());
	}

	@Test
	void catchUpFillsEveryMissingDayUpToYesterdayOnce() throws Exception {
		// earlier tests used far-future days; clear them so the catch-up starts from known ground
		forgetStatements();
		LocalDate yesterday = LocalDate.now(java.time.ZoneOffset.UTC).minusDays(1);
		// nothing pulled yet: start with yesterday
		assertThat(statementService.catchUp()).isEqualTo(1);
		// the days between the last one and yesterday are filled, each once
		forgetStatements();
		statementDone(yesterday.minusDays(4));
		assertThat(statementService.catchUp()).isEqualTo(4);
		assertThat(jdbc.queryForObject("select max(statement_date)::text from payments.provider_statements", String.class)).isEqualTo(yesterday.toString());
		assertThat(statementService.catchUp()).isZero();
		// after a long outage only the window is pulled
		forgetStatements();
		statementDone(yesterday.minusDays(30));
		assertThat(statementService.catchUp()).isEqualTo(7);
		assertThat(jdbc.queryForObject("select min(statement_date)::text from payments.provider_statements where line_count >= 0 and statement_date > ?::date",
				String.class, yesterday.minusDays(30).toString())).isEqualTo(yesterday.minusDays(6).toString());
	}

	@Test
	void payoutsAreMatchedAndMissingOnesFlagged() throws Exception {
		LocalDate day = day();
		String support = support();
		String admin = admin();
		Clinic c = clinic();
		earn(c, 90_000, 10);
		activeDestination(c.nurse(), newNumber());
		String good = submittedPayout(c.nurse(), support, admin, 20_000);
		payoutDone(good, 20_000);
		Clinic other = clinic();
		earn(other, 90_000, 10);
		activeDestination(other.nurse(), newNumber());
		String lost = submittedPayout(other.nurse(), support, admin, 15_000);
		payoutDone(lost, 15_000);
		Clinic third = clinic();
		earn(third, 90_000, 10);
		activeDestination(third.nurse(), newNumber());
		String wrong = submittedPayout(third.nurse(), support, admin, 12_000);
		payoutDone(wrong, 12_000);
		String ref = jdbc.queryForObject("select provider_payout_reference from payments.payouts where id = ?::uuid", String.class, good);
		String refLost = jdbc.queryForObject("select provider_payout_reference from payments.payouts where id = ?::uuid", String.class, lost);
		String refWrong = jdbc.queryForObject("select provider_payout_reference from payments.payouts where id = ?::uuid", String.class, wrong);
		jdbc.update("update payments.sandbox_payouts set settled_at = ?::timestamptz where provider_payout_reference = ?", day + "T12:00:00Z", ref);
		jdbc.update("update payments.sandbox_payouts set settled_at = ?::timestamptz, amount = amount + 500 where provider_payout_reference = ?",
				day + "T12:30:00Z", refWrong);
		// the provider settled this one on another day, so it is not on this day's statement
		jdbc.update("update payments.sandbox_payouts set settled_at = ?::timestamptz where provider_payout_reference = ?",
				day.minusDays(1) + "T12:00:00Z", refLost);
		// a payout the platform never made
		String unknown = "sbp_unknown_" + UUID.randomUUID().toString().replace("-", "");
		jdbc.update("insert into payments.sandbox_payouts (provider_payout_reference, merchant_payout_reference, destination_mask, amount, currency, state, created_at, settled_at) "
				+ "values (?, 'UNKNOWNPAYOUTREF', '255*****000', 7000, 'TZS', 'SUCCEEDED', now(), ?::timestamptz)", unknown, day + "T10:00:00Z");
		jdbc.update("update payments.payment_intents set statement_matched_at = now() where status = 'SUCCEEDED' and statement_matched_at is null");
		jdbc.update("update payments.refunds set statement_matched_at = now() where status = 'SUCCEEDED' and statement_matched_at is null");
		jdbc.update("update payments.payouts set statement_matched_at = now() where status = 'SUCCEEDED' and statement_matched_at is null and id not in (?::uuid, ?::uuid, ?::uuid)",
				good, lost, wrong);

		assertThat(statementService.processDay(PROVIDER, day)).isTrue();
		assertThat(matched("payouts", good)).isTrue();
		assertThat(exceptionsFor(ref)).isEmpty();
		assertThat(exceptionsFor(refWrong)).containsExactly("AMOUNT_MISMATCH/PAYOUT");
		assertThat(matched("payouts", wrong)).isFalse();
		assertThat(exceptionsFor(unknown)).containsExactly("UNKNOWN_AT_PLATFORM/PAYOUT");
		assertThat(exceptionsFor(refLost)).containsExactly("MISSING_AT_PROVIDER/PAYOUT");
		assertThat(matched("payouts", lost)).isFalse();
	}
}
