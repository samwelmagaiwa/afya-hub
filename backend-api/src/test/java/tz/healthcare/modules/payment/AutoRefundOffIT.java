package tz.healthcare.modules.payment;

import static org.assertj.core.api.Assertions.assertThat;

import org.junit.jupiter.api.Test;
import org.springframework.test.context.TestPropertySource;

/** With the switch off, cancelled payments wait for staff and nothing is sent by the system. */
@TestPropertySource(properties = "afya.payments.auto-refund-enabled=false")
class AutoRefundOffIT extends RefundTestBase {

	@Test
	void nothingIsRefundedBySystem() throws Exception {
		Paid p = paid(30_000);
		cancel(p);
		assertThat(sweepAndRefund()).isZero();
		assertThat(refundCount(p.payment())).isZero();
		assertThat(followUp(p.payment())).isEqualTo("REFUND_REQUIRED");
		// staff still can
		String refund = submittedRefund(support(), admin(), p.payment(), 30_000);
		refundDone(refund, 30_000);
		assertThat(followUp(p.payment())).isNull();
	}
}
