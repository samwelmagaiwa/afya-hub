package tz.healthcare.modules.payment.application.service;

import org.slf4j.Logger;
import org.slf4j.LoggerFactory;
import org.springframework.scheduling.annotation.Scheduled;
import org.springframework.stereotype.Component;

/** The timer of the payments module. A failing run never stops the timer and never reaches a caller. */
@Component
class PaymentSweepJob {

	private static final Logger log = LoggerFactory.getLogger(PaymentSweepJob.class);

	private final PaymentReconciliationService reconciliation;

	PaymentSweepJob(PaymentReconciliationService reconciliation) {
		this.reconciliation = reconciliation;
	}

	@Scheduled(fixedDelayString = "PT${afya.payments.sweep-seconds:60}S", initialDelayString = "PT45S")
	void sweep() {
		try {
			reconciliation.sweep();
		}
		catch (RuntimeException ex) {
			log.error("Payment sweep failed", ex);
		}
	}
}
