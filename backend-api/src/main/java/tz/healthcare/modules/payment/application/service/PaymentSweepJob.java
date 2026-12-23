package tz.healthcare.modules.payment.application.service;

import org.slf4j.Logger;
import org.slf4j.LoggerFactory;
import org.springframework.boot.autoconfigure.condition.ConditionalOnProperty;
import org.springframework.scheduling.annotation.Scheduled;
import org.springframework.stereotype.Component;

/**
 * The timers of the payments module: the sweep (expire, flag, refund) and the daily statement pull. A failing run never
 * stops a timer and never reaches a caller. Tests switch the timers off ({@code afya.payments.jobs-enabled=false}) and run
 * the services themselves, so a background run cannot change a payment in the middle of a test.
 */
@ConditionalOnProperty(prefix = "afya.payments", name = "jobs-enabled", havingValue = "true", matchIfMissing = true)
@Component
class PaymentSweepJob {

	private static final Logger log = LoggerFactory.getLogger(PaymentSweepJob.class);

	private final PaymentReconciliationService reconciliation;
	private final AutoRefundRunner autoRefunds;
	private final StatementService statements;
	private final PayoutAccountService payoutAccounts;
	private final PayoutNotificationRelay payoutNotifications;

	PaymentSweepJob(PaymentReconciliationService reconciliation, AutoRefundRunner autoRefunds, StatementService statements,
			PayoutAccountService payoutAccounts, PayoutNotificationRelay payoutNotifications) {
		this.payoutAccounts = payoutAccounts;
		this.payoutNotifications = payoutNotifications;
		this.reconciliation = reconciliation;
		this.autoRefunds = autoRefunds;
		this.statements = statements;
	}

	@Scheduled(fixedDelayString = "PT${afya.payments.sweep-seconds:60}S", initialDelayString = "PT45S")
	void sweep() {
		try {
			reconciliation.sweep();
			autoRefunds.run();
			payoutAccounts.promoteDue();
			payoutNotifications.deliverPending();
		}
		catch (RuntimeException ex) {
			log.error("Payment sweep failed", ex);
		}
	}

	@Scheduled(fixedDelayString = "PT${afya.payments.statement-check-seconds:3600}S", initialDelayString = "PT2M")
	void pullStatements() {
		try {
			statements.catchUp();
		}
		catch (RuntimeException ex) {
			log.error("Statement pull failed", ex);
		}
	}
}
