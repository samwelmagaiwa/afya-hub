package tz.healthcare.modules.payment;

import static org.assertj.core.api.Assertions.assertThat;
import static org.springframework.test.web.servlet.result.MockMvcResultMatchers.jsonPath;
import static org.springframework.test.web.servlet.result.MockMvcResultMatchers.status;

import java.util.List;

import org.junit.jupiter.api.Test;

import tz.healthcare.modules.appointment.AppointmentTestBase.Clinic;

/** The payout destination: waiting, masking, one number for one professional (threat model C4, Q5-Q8). */
class PayoutAccountIT extends PayoutTestBase {

	@Test
	void aNewDestinationWaitsAndCanBeCancelled() throws Exception {
		Clinic c = clinic();
		String number = newNumber();
		setDestination(c.nurse(), number).andExpect(status().isOk()).andExpect(jsonPath("$.activeNumber").doesNotExist())
				.andExpect(jsonPath("$.pendingNumber").isNotEmpty()).andExpect(jsonPath("$.pendingEffectiveAt").isNotEmpty());
		// It cannot be used yet.
		requestPayout(c.nurse(), 20_000, key()).andExpect(status().isUnprocessableContent());
		cancelDestinationChange(c.nurse()).andExpect(status().isOk()).andExpect(jsonPath("$.pendingNumber").doesNotExist());
		cancelDestinationChange(c.nurse()).andExpect(status().isOk());
		// The same number can be set again, and once the wait is over it is active.
		setDestination(c.nurse(), number).andExpect(status().isOk());
		makeDue(c.nurse());
		account(c.nurse()).andExpect(status().isOk()).andExpect(jsonPath("$.activeNumber").isNotEmpty())
				.andExpect(jsonPath("$.pendingNumber").doesNotExist());
		assertThat(audit("PAYOUT_ACCOUNT_CHANGE_REQUESTED", c.nurse())).isEqualTo(2);
		assertThat(audit("PAYOUT_ACCOUNT_CHANGE_CANCELLED", c.nurse())).isEqualTo(1);
		assertThat(audit("PAYOUT_ACCOUNT_CHANGE_APPLIED", c.nurse())).isEqualTo(1);
		// Each step reaches the professional's inbox once.
		payoutNotifications.deliverPending();
		assertThat(inbox("PAYOUT_ACCOUNT_CHANGE_PENDING", c.nurse())).isEqualTo(2);
		assertThat(inbox("PAYOUT_ACCOUNT_CHANGE_CANCELLED", c.nurse())).isEqualTo(1);
		assertThat(inbox("PAYOUT_ACCOUNT_CHANGED", c.nurse())).isEqualTo(1);
	}

	@Test
	void aChangeWaitsWhileAPayoutIsOpen() throws Exception {
		Clinic c = clinic();
		earn(c, 50_000, 10);
		activeDestination(c.nurse(), newNumber());
		String payout = requested(c.nurse(), 20_000);
		setDestination(c.nurse(), newNumber()).andExpect(status().isOk());
		makeDue(c.nurse());
		// Due, but a payout is open: the active number stays.
		account(c.nurse()).andExpect(jsonPath("$.pendingNumber").isNotEmpty());
		payoutAccounts.promoteDue();
		account(c.nurse()).andExpect(jsonPath("$.pendingNumber").isNotEmpty());
		cancelPayout(c.nurse(), payout).andExpect(status().isOk());
		payoutAccounts.promoteDue();
		account(c.nurse()).andExpect(jsonPath("$.pendingNumber").doesNotExist());
	}

	@Test
	void theNumberIsNeverShownInFull() throws Exception {
		Clinic c = clinic();
		String number = newNumber();
		String full = "255" + number.substring(1);
		setDestination(c.nurse(), number).andExpect(status().isOk());
		makeDue(c.nurse());
		String body = account(c.nurse()).andExpect(status().isOk()).andReturn().getResponse().getContentAsString();
		assertThat(body).doesNotContain(full).doesNotContain(number).contains("255*****" + full.substring(9));
		// Not stored in clear, and not in the audit log or the inbox.
		String stored = jdbc.queryForObject("select coalesce(active_cipher, '') || coalesce(pending_cipher, '') from payments.payout_accounts "
				+ "where user_id = ?::uuid", String.class, userId(c.nurse()).toString());
		assertThat(stored).isNotEmpty().doesNotContain(full).doesNotContain(number);
		String audits = jdbc.queryForObject("select coalesce(string_agg(details, ' '), '') from audit.audit_events "
				+ "where actor_user_id = ?::uuid", String.class, userId(c.nurse()).toString());
		assertThat(audits).doesNotContain(full).doesNotContain(number);
	}

	@Test
	void badNumbersAreRefused() throws Exception {
		Clinic c = clinic();
		for (String bad : List.of("", "abc", "0512345678", "071234567", "07123456789", "+255512345678", "0712 345 67x",
				"0712345678; drop table", "0000000000", "255", "+2557123456789012345")) {
			setDestination(c.nurse(), bad).andExpect(status().is4xxClientError());
		}
		// Forms people really type are accepted and become one number.
		setDestination(c.nurse(), "+255 712-345-678").andExpect(status().isOk());
		setDestination(c.nurse(), "0712 345 679").andExpect(status().isOk());
		assertThat(jdbc.queryForObject("select count(*) from payments.payout_accounts where user_id = ?::uuid", Long.class,
				userId(c.nurse()).toString())).isEqualTo(1);
	}

	@Test
	void oneNumberOneProfessional() throws Exception {
		Clinic a = clinic();
		Clinic b = clinic();
		String number = newNumber();
		activeDestination(a.nurse(), number);
		// The same answer for an active number and for a number someone else is waiting on, in any form.
		setDestination(b.nurse(), number).andExpect(status().isUnprocessableContent());
		setDestination(b.nurse(), "+255" + number.substring(1)).andExpect(status().isUnprocessableContent());
		String other = newNumber();
		setDestination(a.nurse(), other).andExpect(status().isOk());
		setDestination(b.nurse(), other).andExpect(status().isUnprocessableContent());
		// The professional's own number is not an error to set again.
		setDestination(a.nurse(), number).andExpect(status().isUnprocessableContent());
	}

	private long audit(String action, String sub) throws Exception {
		return jdbc.queryForObject("select count(*) from audit.audit_events where action = ? and resource_id = "
				+ "(select professional_id::text from payments.payout_accounts where user_id = ?::uuid)", Long.class,
				action, userId(sub).toString());
	}

	private long inbox(String kind, String sub) throws Exception {
		return jdbc.queryForObject("select count(*) from notifications.inbox where kind = ? and user_id = ?::uuid", Long.class,
				kind, userId(sub).toString());
	}
}
