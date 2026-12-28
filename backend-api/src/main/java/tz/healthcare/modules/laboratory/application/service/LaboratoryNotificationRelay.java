package tz.healthcare.modules.laboratory.application.service;

import java.time.Clock;
import java.time.Duration;

import org.slf4j.Logger;
import org.slf4j.LoggerFactory;
import org.springframework.stereotype.Component;
import org.springframework.transaction.annotation.Transactional;

import tz.healthcare.modules.laboratory.domain.repository.LaboratoryRepository;
import tz.healthcare.shared.ports.NotificationSink;

/**
 * Hands result notifications to the notifications module, at least once; the inbox ignores a repeat. A row that keeps
 * failing is skipped after ten tries and never blocks the ones behind it. An entry names a kind and a referral id only.
 */
@Component
public class LaboratoryNotificationRelay {

	private static final Logger log = LoggerFactory.getLogger(LaboratoryNotificationRelay.class);
	private static final int BATCH = 100;
	private static final Duration KEEP_DELIVERED = Duration.ofDays(30);
	private static final String SOURCE = "laboratory";

	private final LaboratoryRepository repository;
	private final NotificationSink sink;
	private final Clock clock = Clock.systemUTC();

	LaboratoryNotificationRelay(LaboratoryRepository repository, NotificationSink sink) {
		this.repository = repository;
		this.sink = sink;
	}

	/** Delivers one batch and returns how many were delivered. */
	@Transactional("laboratoryTx")
	public int deliverPending() {
		int sent = 0;
		for (var row : repository.claimNotifications(BATCH)) {
			try {
				sink.deliver(row.recipientUserId(), row.kind(), row.subjectId(), SOURCE, row.id());
				repository.markNotificationSent(row.id(), clock.instant());
				sent++;
			}
			catch (RuntimeException ex) {
				log.warn("Laboratory notification {} failed ({})", row.id(), ex.getClass().getSimpleName());
				repository.markNotificationFailed(row.id());
			}
		}
		return sent;
	}

	@Transactional("laboratoryTx")
	public int purgeDelivered() {
		return repository.deleteNotificationsSentBefore(clock.instant().minus(KEEP_DELIVERED));
	}
}
