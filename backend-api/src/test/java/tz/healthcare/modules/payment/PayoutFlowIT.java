package tz.healthcare.modules.payment;

import static org.assertj.core.api.Assertions.assertThat;
import static org.springframework.test.web.servlet.result.MockMvcResultMatchers.jsonPath;
import static org.springframework.test.web.servlet.result.MockMvcResultMatchers.status;

import org.junit.jupiter.api.Test;

import tz.healthcare.modules.appointment.AppointmentTestBase.Clinic;

/** From a request to money sent, and the ways it stops on the way (threat model C5, C6, C7, Q10, Q11). */
class PayoutFlowIT extends PayoutTestBase {

	private String sup;
	private String adm;

	private Clinic ready(long earned) throws Exception {
		Clinic c = clinic();
		earn(c, earned, 10);
		activeDestination(c.nurse(), newNumber());
		sup = support();
		adm = admin();
		return c;
	}

	@Test
	void aPayoutGoesFromRequestToMoneySent() throws Exception {
		Clinic c = ready(100_000);
		String id = requested(c.nurse(), 40_000);
		reviewPayout(sup, id, "RECOMMEND", "Looks right").andExpect(status().isOk()).andExpect(jsonPath("$.status").value("REVIEWED"))
				.andExpect(jsonPath("$.reviewedByMe").value(true));
		assertThat(jdbc.queryForObject("select count(*) from payments.sandbox_payouts", Long.class)).isNotNull();
		long before = jdbc.queryForObject("select count(*) from payments.sandbox_payouts", Long.class);
		decidePayout(adm, id, "APPROVE", null).andExpect(status().isOk()).andExpect(jsonPath("$.status").value("SUBMITTED"))
				.andExpect(jsonPath("$.reviewedByMe").value(false));
		assertThat(jdbc.queryForObject("select count(*) from payments.sandbox_payouts", Long.class)).isEqualTo(before + 1);
		// The provider got the amount and only a masked number.
		String stored = jdbc.queryForObject("select destination_mask || '/' || amount from payments.sandbox_payouts "
				+ "where merchant_payout_reference = ?", String.class, merchantPayoutReference(id));
		assertThat(stored).matches("255\\*{5}\\d{3}/40000");
		// Nothing is posted until the provider says it is done.
		assertThat(payoutLedger(id, "debit", "PAYABLE_PROVIDER")).isZero();
		assertThat(payoutStatus(id)).isEqualTo("SUBMITTED");
		payoutDone(id, 40_000);
		assertThat(payoutStatus(id)).isEqualTo("SUCCEEDED");
		assertThat(payoutLedger(id, "debit", "PAYABLE_PROVIDER")).isEqualTo(40_000);
		assertThat(payoutLedger(id, "credit", "GATEWAY_RECEIVABLE")).isEqualTo(40_000);
		mvc.perform(as(org.springframework.test.web.servlet.request.MockMvcRequestBuilders.get("/api/v1/payouts"), c.nurse()))
				.andExpect(status().isOk()).andExpect(jsonPath("$.items[0].status").value("SUCCEEDED"))
				.andExpect(jsonPath("$.items[0].destination").value(org.hamcrest.Matchers.startsWith("255*****")));
		payoutNotifications.deliverPending();
		assertThat(jdbc.queryForObject("select count(*) from notifications.inbox where kind = 'PAYOUT_SUCCEEDED' and user_id = ?::uuid and subject_id = ?::uuid",
				Long.class, userId(c.nurse()).toString(), id)).isEqualTo(1);
		// One audit trail from request to success.
		for (String action : new String[] { "PAYOUT_REQUESTED", "PAYOUT_REVIEWED", "PAYOUT_APPROVED", "PAYOUT_SUBMITTED", "PAYOUT_SUCCEEDED" }) {
			assertThat(jdbc.queryForObject("select count(*) from audit.audit_events where action = ? and resource_id = ?", Long.class, action, id))
					.as(action).isEqualTo(1);
		}
		assertThat(jdbc.queryForObject("select count(*) from payments.payout_status_history where payout_id = ?::uuid", Long.class, id)).isEqualTo(5);
	}

	@Test
	void rejectionsNeedAReasonAndEndTheRequest() throws Exception {
		Clinic c = ready(100_000);
		String first = requested(c.nurse(), 20_000);
		reviewPayout(sup, first, "REJECT", null).andExpect(status().isUnprocessableContent());
		reviewPayout(sup, first, "REJECT", "The number does not match the licence").andExpect(status().isOk())
				.andExpect(jsonPath("$.status").value("REJECTED"));
		// The first decision stands.
		reviewPayout(sup, first, "RECOMMEND", null).andExpect(status().isOk()).andExpect(jsonPath("$.status").value("REJECTED"));
		cancelPayout(c.nurse(), first).andExpect(status().isUnprocessableContent());
		// A new request is possible; the administrator may refuse it too, and an approved one cannot be called back.
		String second = requested(c.nurse(), 20_000);
		reviewPayout(sup, second, "RECOMMEND", null).andExpect(status().isOk());
		decidePayout(adm, second, "REJECT", null).andExpect(status().isUnprocessableContent());
		decidePayout(adm, second, "REJECT", "Not today").andExpect(status().isOk()).andExpect(jsonPath("$.status").value("REJECTED"));
		String third = submittedPayout(c.nurse(), sup, adm, 20_000);
		cancelPayout(c.nurse(), third).andExpect(status().isUnprocessableContent());
		assertThat(payoutStatus(third)).isEqualTo("SUBMITTED");
	}

	@Test
	void anAdministratorCannotApproveWhatWasNotReviewed() throws Exception {
		Clinic c = ready(100_000);
		String id = requested(c.nurse(), 20_000);
		decidePayout(adm, id, "APPROVE", null).andExpect(status().isOk()).andExpect(jsonPath("$.status").value("REQUESTED"));
		assertThat(payoutStatus(id)).isEqualTo("REQUESTED");
		assertThat(jdbc.queryForObject("select count(*) from payments.sandbox_payouts where merchant_payout_reference = ?", Long.class,
				merchantPayoutReference(id))).isZero();
	}

	@Test
	void approvalChecksTheBalanceAgain() throws Exception {
		Clinic c = clinic();
		String payment = earn(c, 100_000, 10);
		long owed = ledgerSum(payment, "credit", "PAYABLE_PROVIDER");
		activeDestination(c.nurse(), newNumber());
		sup = support();
		adm = admin();
		String id = requested(c.nurse(), owed);
		reviewPayout(sup, id, "RECOMMEND", null).andExpect(status().isOk());
		// Before the administrator decides, part of it is refunded to the patient.
		refundDone(submittedRefund(sup, adm, payment, 30_000), 30_000);
		decidePayout(adm, id, "APPROVE", null).andExpect(status().isUnprocessableContent());
		assertThat(payoutStatus(id)).isEqualTo("REVIEWED");
		assertThat(jdbc.queryForObject("select count(*) from payments.sandbox_payouts where merchant_payout_reference = ?", Long.class,
				merchantPayoutReference(id))).isZero();
		decidePayout(adm, id, "REJECT", "Balance changed").andExpect(status().isOk());
	}

	@Test
	void aChangedDestinationStopsTheSend() throws Exception {
		Clinic c = ready(100_000);
		String id = requested(c.nurse(), 20_000);
		reviewPayout(sup, id, "RECOMMEND", null).andExpect(status().isOk());
		jdbc.update("update payments.payout_accounts set active_version = active_version + 1 where user_id = ?::uuid", userId(c.nurse()).toString());
		decidePayout(adm, id, "APPROVE", null).andExpect(status().isUnprocessableContent());
		assertThat(payoutStatus(id)).isEqualTo("REVIEWED");
		assertThat(jdbc.queryForObject("select count(*) from payments.sandbox_payouts where merchant_payout_reference = ?", Long.class,
				merchantPayoutReference(id))).isZero();
	}

	@Test
	void aFailedPayoutFreesTheMoneyAndTheSlot() throws Exception {
		Clinic c = ready(100_000);
		String id = submittedPayout(c.nurse(), sup, adm, 30_000);
		providerPayoutSays(id, "FAILED");
		payoutCallback(id, 30_000, "FAILED").andExpect(status().isOk());
		assertThat(payoutStatus(id)).isEqualTo("FAILED");
		assertThat(payoutLedger(id, "debit", "PAYABLE_PROVIDER")).isZero();
		balance(c.nurse()).andExpect(jsonPath("$.committedAmount").value(0)).andExpect(jsonPath("$.payoutOpen").value(false));
		requested(c.nurse(), 30_000);
	}
}
