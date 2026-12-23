package tz.healthcare.modules.payment;

import static org.assertj.core.api.Assertions.assertThat;
import static org.springframework.test.web.servlet.request.MockMvcRequestBuilders.post;
import static org.springframework.test.web.servlet.result.MockMvcResultMatchers.jsonPath;
import static org.springframework.test.web.servlet.result.MockMvcResultMatchers.status;

import org.junit.jupiter.api.Test;

import tz.healthcare.modules.appointment.AppointmentTestBase.Clinic;

/** What a professional may withdraw: completed, seasoned, net of refunds and disputes (threat model C2, Q2, Q3). */
class PayoutBalanceIT extends PayoutTestBase {

	private long net(String payment) {
		return ledgerSum(payment, "credit", "PAYABLE_PROVIDER") - ledgerSum(payment, "debit", "PAYABLE_PROVIDER");
	}

	@Test
	void onlyCompletedAndSeasonedEarningsAreAvailable() throws Exception {
		Clinic c = clinic();
		// Paid but the visit has not happened yet.
		String patient = patient();
		String appointment = awaitingPayment(c, patient, 40_000);
		String notDone = openPayment(patient, appointment);
		providerPays(notDone, 40_000).andExpect(status().isOk());
		reconciliation.sweep();
		String seasoned = earn(c, 60_000, 8);
		String fresh = earn(c, 30_000, 2);
		balance(c.nurse()).andExpect(status().isOk())
				.andExpect(jsonPath("$.availableAmount").value(net(seasoned)))
				.andExpect(jsonPath("$.inHoldAmount").value(net(fresh)))
				.andExpect(jsonPath("$.notCompletedAmount").value(net(notDone)))
				.andExpect(jsonPath("$.disputedAmount").value(0))
				.andExpect(jsonPath("$.committedAmount").value(0))
				.andExpect(jsonPath("$.shortfallAmount").value(0))
				.andExpect(jsonPath("$.holdDays").value(7))
				.andExpect(jsonPath("$.destinationReady").value(false));
		// The completion time is remembered once, from the visit, and the sweep never moves it.
		jdbc.update("update payments.payment_intents set service_completed_at = now() - interval '1 day' where id = ?::uuid", seasoned);
		reconciliation.sweep();
		balance(c.nurse()).andExpect(jsonPath("$.availableAmount").value(0));
		jdbc.update("update payments.payment_intents set service_completed_at = now() - interval '9 days' where id = ?::uuid", seasoned);
		balance(c.nurse()).andExpect(jsonPath("$.availableAmount").value(net(seasoned)));
		// Someone else's earnings are not mine.
		Clinic other = clinic();
		balance(other.nurse()).andExpect(jsonPath("$.availableAmount").value(0)).andExpect(jsonPath("$.inHoldAmount").value(0));
	}

	@Test
	void refundsAndDisputesComeOffTheBalance() throws Exception {
		Clinic c = clinic();
		String refunded = earn(c, 100_000, 10);
		String disputed = earn(c, 50_000, 10);
		long before = net(refunded) + net(disputed);
		balance(c.nurse()).andExpect(jsonPath("$.availableAmount").value(before));
		// A refund of 30,000 that went through.
		refundDone(submittedRefund(support(), admin(), refunded, 30_000), 30_000);
		long afterRefund = net(refunded) + net(disputed);
		assertThat(afterRefund).isLessThan(before);
		balance(c.nurse()).andExpect(jsonPath("$.availableAmount").value(afterRefund));
		// An open dispute holds that payment's money until it is decided.
		dispute(disputed, newDisputeId(), 50_000, "OPEN", "OPENED").andExpect(status().isOk());
		balance(c.nurse()).andExpect(jsonPath("$.availableAmount").value(net(refunded)))
				.andExpect(jsonPath("$.disputedAmount").value(net(disputed)));
	}

	@Test
	void whatWasPaidOutIsNotAvailableAgainAndARefundAfterwardsShowsAsShortfall() throws Exception {
		Clinic c = clinic();
		String payment = earn(c, 100_000, 10);
		long owed = net(payment);
		activeDestination(c.nurse(), newNumber());
		String support = support();
		String admin = admin();
		String payout = submittedPayout(c.nurse(), support, admin, owed);
		payoutDone(payout, owed);
		balance(c.nurse()).andExpect(jsonPath("$.availableAmount").value(0)).andExpect(jsonPath("$.committedAmount").value(owed));
		// The patient is refunded afterwards: the books now owe the platform, shown but never negative.
		refundDone(submittedRefund(support, admin, payment, 40_000), 40_000);
		balance(c.nurse()).andExpect(jsonPath("$.availableAmount").value(0))
				.andExpect(jsonPath("$.shortfallAmount").value(org.hamcrest.Matchers.greaterThan(0)));
		requestPayout(c.nurse(), 10_000, key()).andExpect(status().isUnprocessableContent());
	}
}
