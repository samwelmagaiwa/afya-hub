package tz.healthcare.modules.payment;

import static org.assertj.core.api.Assertions.assertThat;
import static org.springframework.test.web.servlet.result.MockMvcResultMatchers.status;

import org.junit.jupiter.api.Test;

import tz.healthcare.modules.appointment.AppointmentTestBase.Clinic;

/** The provider's payout callbacks: a claim, confirmed by asking, matched on amount, once only (threat model C7, Q10). */
class PayoutCallbackIT extends PayoutTestBase {

	private String submitted(long amount) throws Exception {
		Clinic c = clinic();
		earn(c, 100_000, 10);
		activeDestination(c.nurse(), newNumber());
		return submittedPayout(c.nurse(), support(), admin(), amount);
	}

	@Test
	void aClaimIsNotEnoughTheProviderMustConfirm() throws Exception {
		String id = submitted(30_000);
		// The callback says succeeded, the provider's books say still pending.
		payoutCallback(id, 30_000, "SUCCEEDED").andExpect(status().isOk());
		assertThat(payoutStatus(id)).isEqualTo("SUBMITTED");
		assertThat(payoutLedger(id, "debit", "PAYABLE_PROVIDER")).isZero();
		// The callback says failed, the books say otherwise.
		payoutCallback(id, 30_000, "FAILED").andExpect(status().isOk());
		assertThat(payoutStatus(id)).isEqualTo("SUBMITTED");
		// Anything else is ignored.
		payoutCallback(id, 30_000, "WHATEVER").andExpect(status().isOk());
		assertThat(payoutStatus(id)).isEqualTo("SUBMITTED");
	}

	@Test
	void wrongAmountsAndUnknownPayoutsChangeNothing() throws Exception {
		String id = submitted(30_000);
		providerPayoutSays(id, "SUCCEEDED");
		payoutCallback(id, 29_999, "SUCCEEDED").andExpect(status().isOk());
		payoutCallback(id, 30_001, "SUCCEEDED").andExpect(status().isOk());
		signedCallback("{\"eventId\":\"" + newEventId() + "\",\"type\":\"PAYOUT\",\"merchantReference\":\"" + merchantPayoutReference(id)
				+ "\",\"status\":\"SUCCEEDED\",\"amount\":30000,\"currency\":\"USD\"}").andExpect(status().isOk());
		signedCallback("{\"eventId\":\"" + newEventId() + "\",\"type\":\"PAYOUT\",\"merchantReference\":\"AFPUNKNOWNREFERENCE1\","
				+ "\"status\":\"SUCCEEDED\",\"amount\":30000,\"currency\":\"TZS\"}").andExpect(status().isOk());
		assertThat(payoutStatus(id)).isEqualTo("SUBMITTED");
		assertThat(payoutLedger(id, "debit", "PAYABLE_PROVIDER")).isZero();
		// The right one finishes it.
		payoutCallback(id, 30_000, "SUCCEEDED").andExpect(status().isOk());
		assertThat(payoutStatus(id)).isEqualTo("SUCCEEDED");
	}

	@Test
	void aFinishedPayoutNeverChangesAndIsPostedOnce() throws Exception {
		String id = submitted(30_000);
		payoutDone(id, 30_000);
		String event = newEventId();
		String body = "{\"eventId\":\"" + event + "\",\"type\":\"PAYOUT\",\"merchantReference\":\"" + merchantPayoutReference(id)
				+ "\",\"status\":\"SUCCEEDED\",\"amount\":30000,\"currency\":\"TZS\"}";
		signedCallback(body).andExpect(status().isOk());
		signedCallback(body).andExpect(status().isOk());
		payoutCallback(id, 30_000, "SUCCEEDED").andExpect(status().isOk());
		// A later claim of failure, even if the provider flipped its books, does not undo it.
		providerPayoutSays(id, "FAILED");
		payoutCallback(id, 30_000, "FAILED").andExpect(status().isOk());
		assertThat(payoutStatus(id)).isEqualTo("SUCCEEDED");
		assertThat(payoutLedger(id, "debit", "PAYABLE_PROVIDER")).isEqualTo(30_000);
		assertThat(jdbc.queryForObject("select count(distinct posting_id) from payments.ledger_entries where payout_id = ?::uuid", Long.class, id))
				.isEqualTo(1L);
	}

	@Test
	void aPayoutNotYetSentCannotBeFinishedByCallback() throws Exception {
		Clinic c = clinic();
		earn(c, 100_000, 10);
		activeDestination(c.nurse(), newNumber());
		String id = requested(c.nurse(), 20_000);
		payoutCallback(id, 20_000, "SUCCEEDED").andExpect(status().isOk());
		assertThat(payoutStatus(id)).isEqualTo("REQUESTED");
		assertThat(payoutLedger(id, "debit", "PAYABLE_PROVIDER")).isZero();
	}
}
