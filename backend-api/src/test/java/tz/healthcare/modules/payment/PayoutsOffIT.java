package tz.healthcare.modules.payment;

import static org.assertj.core.api.Assertions.assertThat;
import static org.springframework.test.web.servlet.result.MockMvcResultMatchers.status;

import org.junit.jupiter.api.Test;
import org.springframework.test.context.TestPropertySource;

import tz.healthcare.modules.appointment.AppointmentTestBase.Clinic;

/** With payouts switched off, earnings can be read and nothing can be asked for or redirected (threat model C14, Q15). */
@TestPropertySource(properties = "afya.payments.payouts.enabled=false")
class PayoutsOffIT extends PayoutTestBase {

	@Test
	void nothingCanBeAskedForWhilePayoutsAreOff() throws Exception {
		Clinic c = clinic();
		earn(c, 100_000, 10);
		balance(c.nurse()).andExpect(status().isOk());
		account(c.nurse()).andExpect(status().isOk());
		setDestination(c.nurse(), newNumber()).andExpect(status().isUnprocessableContent());
		requestPayout(c.nurse(), 20_000, key()).andExpect(status().isUnprocessableContent());
		assertThat(payoutCount(c.nurse())).isZero();
		assertThat(jdbc.queryForObject("select count(*) from payments.payout_accounts where user_id = ?::uuid", Long.class, userId(c.nurse()).toString()))
				.isZero();
	}
}
