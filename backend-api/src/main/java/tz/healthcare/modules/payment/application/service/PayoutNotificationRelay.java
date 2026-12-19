package tz.healthcare.modules.payment.application.service;

import java.time.Clock;

import org.slf4j.Logger;
import org.slf4j.LoggerFactory;
import org.springframework.stereotype.Component;
import org.springframework.transaction.annotation.Transactional;

import tz.healthcare.modules.payment.domain.repository.PayoutRepository;
import tz.healthcare.shared.ports.NotificationSink;

/**
 * Hands payout notifications to the notifications module. Delivery is at least once and the inbox ignores a repeat. A row that
 * keeps failing is skipped after ten tries and never blocks the ones behind it. An entry names a kind and an id, never an amount
 * or a number.
 */
@Component
public class PayoutNotificationRelay {

	private static final Logger log = LoggerFactory.getLogger(PayoutNotificationRelay.class);
	private static final int BATCH = 100;
	private static final String SOURCE = "payments";

	private final PayoutRepository payouts;
	private final NotificationSink sink;
	private final Clock clock = Clock.systemUTC();

	PayoutNotificationRelay(PayoutRepository payouts, NotificationSink sink) {
		this.payouts = payouts;
		this.sink = sink;
	}

	/** Delivers one batch and returns how many were delivered. */
	@Transactional("paymentsTx")
	public int deliverPending() {
		int sent = 0;
		for (var row : payouts.claimNotifications(BATCH)) {
			try {
				sink.deliver(row.recipientUserId(), row.kind(), row.subjectId(), SOURCE, row.id());
				payouts.markNotificationSent(row.id(), clock.instant());
				sent++;
			}
			catch (RuntimeException ex) {
				log.warn("Payout notification {} failed ({})", row.id(), ex.getClass().getSimpleName());
				payouts.markNotificationFailed(row.id());
			}
		}
		return sent;
	}
}
