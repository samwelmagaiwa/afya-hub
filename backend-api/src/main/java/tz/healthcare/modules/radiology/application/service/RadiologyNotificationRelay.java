package tz.healthcare.modules.radiology.application.service;

import java.time.Clock;
import java.time.Duration;

import org.slf4j.Logger;
import org.slf4j.LoggerFactory;
import org.springframework.stereotype.Component;
import org.springframework.transaction.annotation.Transactional;

import tz.healthcare.modules.radiology.domain.repository.RadiologyRepository;
import tz.healthcare.shared.ports.NotificationSink;

/**
 * Hands result notifications to the notifications module, at least once; the inbox ignores a repeat. A row that keeps
 * failing is skipped after ten tries and never blocks the ones behind it. An entry names a kind and a referral id only.
 */
@Component
public class RadiologyNotificationRelay {

	private static final Logger log = LoggerFactory.getLogger(RadiologyNotificationRelay.class);
	private static final int BATCH = 100;
	private static final Duration KEEP_DELIVERED = Duration.ofDays(30);
	private static final String SOURCE = "radiology";

	private final RadiologyRepository repository;
	private final NotificationSink sink;
	private final Clock clock = Clock.systemUTC();

	RadiologyNotificationRelay(RadiologyRepository repository, NotificationSink sink) {
		this.repository = repository;
		this.sink = sink;
	}

	/** Delivers one batch and returns how many were delivered. */
	@Transactional("radiologyTx")
	public int deliverPending() {
		int sent = 0;
		for (var row : repository.claimNotifications(BATCH)) {
			try {
				sink.deliver(row.recipientUserId(), row.kind(), row.subjectId(), SOURCE, row.id());
				repository.markNotificationSent(row.id(), clock.instant());
				sent++;
			}
			catch (RuntimeException ex) {
				log.warn("Radiology notification {} failed ({})", row.id(), ex.getClass().getSimpleName());
				repository.markNotificationFailed(row.id());
			}
		}
		return sent;
	}

	@Transactional("radiologyTx")
	public int purgeDelivered() {
		return repository.deleteNotificationsSentBefore(clock.instant().minus(KEEP_DELIVERED));
	}
}
