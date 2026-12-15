package tz.healthcare.modules.payment;

import static org.assertj.core.api.Assertions.assertThat;
import static org.springframework.test.web.servlet.result.MockMvcResultMatchers.jsonPath;
import static org.springframework.test.web.servlet.result.MockMvcResultMatchers.status;

import org.junit.jupiter.api.Test;
import org.springframework.beans.factory.annotation.Autowired;

import tz.healthcare.modules.payment.application.service.PaymentProperties;

/** The system sends money back when the appointment is cancelled (threat model R6; the owner accepted refunding every cancellation). */
class AutoRefundIT extends RefundTestBase {

	@Autowired
	PaymentProperties properties;

	private String autoRefund(String payment) {
		return jdbc.queryForObject("select id::text from payments.refunds where intent_id = ?::uuid and source = 'AUTOMATIC'", String.class, payment);
	}

	@Test
	void aCancelledAppointmentIsRefundedInFull() throws Exception {
		Paid p = paid(45_000);
		cancel(p);
		sweepAndRefund();
		String refund = autoRefund(p.payment());
		assertThat(refundStatus(refund)).isEqualTo("SUBMITTED");
		assertThat(jdbc.queryForObject("select reason || '/' || amount from payments.refunds where id = ?::uuid", String.class, refund))
				.isEqualTo("APPOINTMENT_CANCELLED/45000");
		assertThat(jdbc.queryForObject("select requested_by is null and decided_by is null from payments.refunds where id = ?::uuid", Boolean.class, refund)).isTrue();
		refundDone(refund, 45_000);
		readPayment(p.patient(), p.payment()).andExpect(jsonPath("$.refundState").value("FULL")).andExpect(jsonPath("$.refunds[0].reason").value("APPOINTMENT_CANCELLED"));
		// the payment is no longer waiting for a refund, and running again does nothing
		assertThat(followUp(p.payment())).isNull();
		sweepAndRefund();
		assertThat(refundCount(p.payment())).isEqualTo(1);
		assertThat(providerRefunds(p.payment())).isEqualTo(1);
	}

	@Test
	void aPaymentThatStandsIsNotRefunded() throws Exception {
		Paid p = paid(12_000);
		sweepAndRefund();
		assertThat(refundCount(p.payment())).isZero();
	}

	@Test
	void whatWasRefundedByHandIsNotRefundedTwice() throws Exception {
		Paid p = paid(40_000);
		String first = submittedRefund(support(), admin(), p.payment(), 15_000);
		refundDone(first, 15_000);
		cancel(p);
		sweepAndRefund();
		assertThat(jdbc.queryForObject("select amount from payments.refunds where id = ?::uuid", Long.class, autoRefund(p.payment()))).isEqualTo(25_000);
		refundDone(autoRefund(p.payment()), 25_000);
		assertThat(activeRefunded(p.payment())).isEqualTo(40_000);
		assertThat(followUp(p.payment())).isNull();
	}

	@Test
	void nothingIsSentWhileARefundIsAlreadyOnItsWay() throws Exception {
		Paid p = paid(30_000);
		requested(support(), p.payment(), 10_000);
		cancel(p);
		sweepAndRefund();
		assertThat(refundCount(p.payment())).isEqualTo(1);
		assertThat(providerRefunds(p.payment())).isZero();
	}

	@Test
	void anOpenDisputeHoldsTheRefund() throws Exception {
		Paid p = paid(30_000);
		dispute(p.payment(), newDisputeId(), 30_000, "OPEN", "OPENED").andExpect(status().isOk());
		cancel(p);
		sweepAndRefund();
		assertThat(refundCount(p.payment())).isZero();
		assertThat(followUp(p.payment())).isEqualTo("REFUND_REQUIRED");
	}

	@Test
	void afterTheFailureLimitStaffTakeOver() throws Exception {
		Paid p = paid(30_000);
		cancel(p);
		reconciliation.sweep();
		for (int i = 0; i < properties.autoRefundMaxFailures(); i++) {
			assertThat(autoRefunds.run()).isGreaterThanOrEqualTo(1);
			String refund = jdbc.queryForObject("select id::text from payments.refunds where intent_id = ?::uuid and status = 'SUBMITTED'", String.class, p.payment());
			providerRefundSays(refund, "FAILED");
			refundCallback(refund, 30_000, "FAILED").andExpect(status().isOk());
			assertThat(refundStatus(refund)).isEqualTo("FAILED");
		}
		long before = refundCount(p.payment());
		autoRefunds.run();
		assertThat(refundCount(p.payment())).isEqualTo(before);
		assertThat(followUp(p.payment())).isEqualTo("REFUND_REQUIRED");
		// staff can still refund it by hand
		String manual = submittedRefund(support(), admin(), p.payment(), 30_000);
		refundDone(manual, 30_000);
		assertThat(followUp(p.payment())).isNull();
	}
}
