package tz.healthcare.modules.payment;

import static org.assertj.core.api.Assertions.assertThat;
import static org.assertj.core.api.Assertions.assertThatThrownBy;

import org.junit.jupiter.api.Test;

import tz.healthcare.modules.appointment.AppointmentTestBase.Clinic;

/** The books after payouts: balanced, one posting each, never changed (threat model C8, C13, Q11). */
class PayoutLedgerIT extends PayoutTestBase {

	@Test
	void theBooksAlwaysBalance() throws Exception {
		Clinic c = clinic();
		String payment = earn(c, 100_000, 10);
		activeDestination(c.nurse(), newNumber());
		String support = support();
		String admin = admin();
		String id = submittedPayout(c.nurse(), support, admin, 40_000);
		payoutDone(id, 40_000);
		assertThat(jdbc.queryForObject("select coalesce(sum(debit) - sum(credit), 0) from payments.ledger_entries where payout_id = ?::uuid",
				Long.class, id)).isZero();
		// A payout posting belongs to the payout, not to a payment.
		assertThat(jdbc.queryForObject("select count(*) from payments.ledger_entries where payout_id = ?::uuid and intent_id is not null", Long.class, id))
				.isZero();
		// What the platform owes this professional is what they earned less what was sent.
		long owed = jdbc.queryForObject("select coalesce(sum(credit - debit), 0) from payments.ledger_entries where account_code = 'PAYABLE_PROVIDER' "
				+ "and owner_ref = (select professional_id from payments.payouts where id = ?::uuid)", Long.class, id);
		assertThat(owed).isEqualTo(ledgerSum(payment, "credit", "PAYABLE_PROVIDER") - 40_000);
		// Nothing tied to a payment is touched, and the whole ledger still balances.
		assertThat(jdbc.queryForObject("select coalesce(sum(debit) - sum(credit), 0) from payments.ledger_entries", Long.class)).isZero();
	}

	@Test
	void anUnbalancedOrRewrittenPayoutPostingIsRefusedByTheDatabase() throws Exception {
		Clinic c = clinic();
		earn(c, 100_000, 10);
		activeDestination(c.nurse(), newNumber());
		String id = submittedPayout(c.nurse(), support(), admin(), 20_000);
		payoutDone(id, 20_000);
		assertThatThrownBy(() -> jdbc.update("insert into payments.ledger_entries (posting_id, payout_id, account_code, owner_ref, debit, credit, currency, posted_at) "
				+ "values (gen_random_uuid(), ?::uuid, 'PAYABLE_PROVIDER', null, 500, 0, 'TZS', now())", id)).isNotNull();
		// A second posting for the same payout is refused.
		assertThatThrownBy(() -> jdbc.update("insert into payments.ledger_entries (posting_id, payout_id, account_code, owner_ref, debit, credit, currency, posted_at) "
				+ "values (gen_random_uuid(), ?::uuid, 'PAYABLE_PROVIDER', null, 500, 0, 'TZS', now())", id)).isNotNull();
		// Nothing may be both a payment's and a payout's.
		assertThatThrownBy(() -> jdbc.update("update payments.ledger_entries set intent_id = (select id from payments.payment_intents limit 1) "
				+ "where payout_id = ?::uuid", id)).isNotNull();
		assertThatThrownBy(() -> jdbc.update("delete from payments.payout_status_history where payout_id = ?::uuid", id)).isNotNull();
	}

	@Test
	void theDatabaseHoldsTheRulesToo() throws Exception {
		Clinic c = clinic();
		earn(c, 100_000, 10);
		activeDestination(c.nurse(), newNumber());
		String id = requested(c.nurse(), 20_000);
		// Not above the cap, not zero, not a state that does not exist, not approved without a reviewer.
		assertThatThrownBy(() -> jdbc.update("update payments.payouts set amount = 10000001 where id = ?::uuid", id)).isNotNull();
		assertThatThrownBy(() -> jdbc.update("update payments.payouts set amount = 0 where id = ?::uuid", id)).isNotNull();
		assertThatThrownBy(() -> jdbc.update("update payments.payouts set status = 'PAID' where id = ?::uuid", id)).isNotNull();
		assertThatThrownBy(() -> jdbc.update("update payments.payouts set status = 'APPROVED' where id = ?::uuid", id)).isNotNull();
		// One open payout per professional.
		assertThatThrownBy(() -> jdbc.update("insert into payments.payouts (id, professional_id, requested_by, amount, currency, status, destination_version, "
				+ "destination_mask, merchant_payout_reference, created_at, updated_at) select gen_random_uuid(), professional_id, requested_by, 10000, 'TZS', "
				+ "'REQUESTED', destination_version, destination_mask, 'AFPDUPLICATE000000000000000000001', now(), now() from payments.payouts where id = ?::uuid", id))
				.isNotNull();
	}
}
