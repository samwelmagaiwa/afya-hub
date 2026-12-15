package tz.healthcare.modules.payment;

import static org.assertj.core.api.Assertions.assertThat;
import static org.assertj.core.api.Assertions.assertThatThrownBy;

import org.junit.jupiter.api.Test;

/** The books after refunds and disputes: balanced, one posting each, never changed (threat model R9, B6, B13). */
class RefundLedgerIT extends RefundTestBase {

	private long imbalance(String payment) {
		return jdbc.queryForObject("select coalesce(sum(debit) - sum(credit), 0) from payments.ledger_entries where intent_id = ?::uuid", Long.class, payment);
	}

	@Test
	void theBooksAlwaysBalance() throws Exception {
		Paid p = paid(100_000);
		assertThat(imbalance(p.payment())).isZero();
		String support = support();
		String admin = admin();
		refundDone(submittedRefund(support, admin, p.payment(), 30_000), 30_000);
		assertThat(imbalance(p.payment())).isZero();
		refundDone(submittedRefund(support, admin, p.payment(), 20_000), 20_000);
		assertThat(imbalance(p.payment())).isZero();
		dispute(p.payment(), newDisputeId(), 50_000, "LOST", "LOST");
		assertThat(imbalance(p.payment())).isZero();
		// every posting is tied to exactly one thing: the payment, a refund or a dispute
		assertThat(jdbc.queryForObject("select count(*) from payments.ledger_entries where intent_id = ?::uuid and refund_id is not null and dispute_id is not null",
				Long.class, p.payment())).isZero();
		assertThat(jdbc.queryForObject("select count(distinct posting_id) from payments.ledger_entries where intent_id = ?::uuid", Long.class, p.payment())).isEqualTo(4L);
		// what the gateway owes the platform is what was paid less what went back and what was lost
		assertThat(ledgerSum(p.payment(), "debit", "GATEWAY_RECEIVABLE") - ledgerSum(p.payment(), "credit", "GATEWAY_RECEIVABLE")).isZero();
	}

	@Test
	void anUnbalancedOrRewrittenPostingIsRefusedByTheDatabase() throws Exception {
		Paid p = paid(10_000);
		String refund = submittedRefund(support(), admin(), p.payment(), 4_000);
		refundDone(refund, 4_000);
		assertThatThrownBy(() -> jdbc.update("insert into payments.ledger_entries (posting_id, intent_id, refund_id, account_code, owner_ref, debit, credit, currency, posted_at) "
				+ "values (gen_random_uuid(), ?::uuid, null, 'DISPUTE_LOSSES', null, 500, 0, 'TZS', now())", p.payment())).isNotNull();
		// a second posting for the same refund is refused
		assertThatThrownBy(() -> jdbc.update("insert into payments.ledger_entries (posting_id, intent_id, refund_id, account_code, owner_ref, debit, credit, currency, posted_at) "
				+ "select gen_random_uuid(), intent_id, ?::uuid, 'PAYABLE_PROVIDER', null, 4000, 0, 'TZS', now() from payments.refunds where id = ?::uuid", refund, refund)).isNotNull();
		assertThatThrownBy(() -> jdbc.update("delete from payments.refund_status_history where refund_id = ?::uuid", refund)).isNotNull();
	}
}
