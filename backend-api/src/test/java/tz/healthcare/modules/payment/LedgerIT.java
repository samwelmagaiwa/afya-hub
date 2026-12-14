package tz.healthcare.modules.payment;

import static org.assertj.core.api.Assertions.assertThat;
import static org.assertj.core.api.Assertions.assertThatThrownBy;
import static org.springframework.test.web.servlet.result.MockMvcResultMatchers.status;

import java.util.UUID;

import org.junit.jupiter.api.Test;

/** The books: balanced postings, nothing changed or removed afterwards (threat model P13, D8). */
class LedgerIT extends PaymentTestBase {

	private String paid(long amount) throws Exception {
		Clinic c = clinic();
		String patient = patient();
		String payment = openPayment(patient, awaitingPayment(c, patient, amount));
		providerPays(payment, amount).andExpect(status().isOk());
		return payment;
	}

	@Test
	void aPaymentPostsBalancedEntriesToTheRightAccounts() throws Exception {
		String payment = paid(36_000);
		assertThat(jdbc.queryForObject("select coalesce(sum(debit),0) from payments.ledger_entries where intent_id = ?::uuid", Long.class, payment))
				.isEqualTo(36_000L);
		assertThat(jdbc.queryForObject("select coalesce(sum(credit),0) from payments.ledger_entries where intent_id = ?::uuid", Long.class, payment))
				.isEqualTo(36_000L);
		assertThat(jdbc.queryForObject("select debit from payments.ledger_entries where intent_id = ?::uuid and account_code = 'GATEWAY_RECEIVABLE'",
				Long.class, payment)).isEqualTo(36_000L);
		assertThat(jdbc.queryForObject("select credit from payments.ledger_entries where intent_id = ?::uuid and account_code = 'PAYABLE_PROVIDER'",
				Long.class, payment)).isEqualTo(36_000L);
		assertThat(jdbc.queryForObject("select count(*) from payments.ledger_entries where intent_id = ?::uuid and account_code = 'PLATFORM_REVENUE'",
				Long.class, payment)).isZero();
		assertThat(jdbc.queryForObject("select count(distinct posting_id) from payments.ledger_entries where intent_id = ?::uuid", Long.class, payment))
				.isEqualTo(1L);
	}

	@Test
	void theLedgerCannotBeChangedOrUnbalanced() throws Exception {
		String payment = paid(12_500);
		assertThatThrownBy(() -> jdbc.update("update payments.ledger_entries set debit = debit + 1 where intent_id = ?::uuid and debit > 0", payment))
				.rootCause().hasMessageContaining("append-only");
		assertThatThrownBy(() -> jdbc.update("delete from payments.ledger_entries where intent_id = ?::uuid", payment))
				.rootCause().hasMessageContaining("append-only");
		assertThatThrownBy(() -> jdbc.update("update payments.payment_status_history set reason = 'X' where payment_id = ?::uuid", payment))
				.rootCause().hasMessageContaining("append-only");
		assertThatThrownBy(() -> jdbc.update("delete from payments.payment_status_history where payment_id = ?::uuid", payment))
				.rootCause().hasMessageContaining("append-only");
		// an unbalanced posting cannot be committed, even by someone who can insert
		UUID posting = UUID.randomUUID();
		assertThatThrownBy(() -> jdbc.update("insert into payments.ledger_entries (posting_id, intent_id, account_code, owner_ref, debit, credit, currency, posted_at) "
				+ "select ?::uuid, id, 'GATEWAY_RECEIVABLE', null, 10, 0, 'TZS', now() from payments.payment_intents where id = ?::uuid",
				posting.toString(), payment)).rootCause().hasMessageContaining("not balanced");
		// a line must be one-sided and positive
		assertThatThrownBy(() -> jdbc.update("insert into payments.ledger_entries (posting_id, intent_id, account_code, owner_ref, debit, credit, currency, posted_at) "
				+ "select gen_random_uuid(), id, 'GATEWAY_RECEIVABLE', null, 10, 10, 'TZS', now() from payments.payment_intents where id = ?::uuid",
				payment)).isInstanceOf(Exception.class);
		assertThat(ledgerRows(payment)).isEqualTo(2);
	}

	@Test
	void aSuccessCannotExistWithoutItsTime_orTwice() throws Exception {
		String payment = paid(7_700);
		assertThatThrownBy(() -> jdbc.update("update payments.payment_intents set settled_at = null where id = ?::uuid", payment))
				.rootCause().hasMessageContaining("payment_intents");
		assertThatThrownBy(() -> jdbc.update("delete from payments.payment_intents where id = ?::uuid", payment)).isInstanceOf(Exception.class);
		assertThat(paymentStatus(payment)).isEqualTo("SUCCEEDED");
	}
}
