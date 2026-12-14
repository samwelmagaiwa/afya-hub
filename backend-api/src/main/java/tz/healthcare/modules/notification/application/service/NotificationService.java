package tz.healthcare.modules.notification.application.service;

import java.time.Clock;
import java.time.Duration;
import java.time.Instant;
import java.util.UUID;

import org.springframework.boot.context.properties.EnableConfigurationProperties;
import org.springframework.stereotype.Service;
import org.springframework.transaction.annotation.Transactional;

import tz.healthcare.modules.notification.application.dto.NotificationDtos.EntryView;
import tz.healthcare.modules.notification.application.dto.NotificationDtos.InboxPage;
import tz.healthcare.modules.notification.domain.model.InboxEntry;
import tz.healthcare.modules.notification.domain.repository.InboxRepository;
import tz.healthcare.shared.error.DomainExceptions.NotFound;
import tz.healthcare.shared.error.DomainExceptions.RuleViolation;
import tz.healthcare.shared.model.NotificationKind;
import tz.healthcare.shared.ports.NotificationSink;
import tz.healthcare.shared.security.CurrentActor;

/**
 * The in-app inbox. It receives deliveries from other modules through {@link NotificationSink} and shows each user their
 * own entries, and nobody else's. Threat model: docs/security/PHASE3B_THREAT_MODEL.md (D1 to D3).
 */
@Service
@EnableConfigurationProperties(NotificationProperties.class)
public class NotificationService implements NotificationSink {

	private static final int MAX_PAGE = 100;

	private final InboxRepository repository;
	private final NotificationProperties properties;
	private final Clock clock = Clock.systemUTC();

	NotificationService(InboxRepository repository, NotificationProperties properties) {
		this.repository = repository;
		this.properties = properties;
	}

	// ---- delivery from other modules ----

	@Override
	@Transactional("notificationsTx")
	public boolean deliver(UUID recipientUserId, String kind, UUID subjectId, String source, long sourceId) {
		NotificationKind known;
		try {
			known = NotificationKind.valueOf(kind);
		}
		catch (IllegalArgumentException | NullPointerException ex) {
			throw new IllegalArgumentException("Unknown notification kind");
		}
		if (recipientUserId == null || subjectId == null || source == null || !source.matches("^[a-z]{3,24}$")) {
			throw new IllegalArgumentException("Incomplete notification");
		}
		return repository.addOnce(new InboxEntry(UUID.randomUUID(), recipientUserId, known.name(), known.subjectType(),
				subjectId, clock.instant(), null), source, sourceId);
	}

	// ---- the signed-in user's own inbox ----

	@Transactional(value = "notificationsTx", readOnly = true)
	public InboxPage mine(boolean unreadOnly, Integer size) {
		UUID user = CurrentActor.require().userId();
		int limit = size == null ? 25 : size;
		if (limit < 1 || limit > MAX_PAGE) {
			throw new RuleViolation("The page size must be 1 to " + MAX_PAGE + ".");
		}
		return new InboxPage(repository.findByUser(user, unreadOnly, limit).stream().map(EntryView::of).toList(),
				repository.countUnread(user));
	}

	/** Idempotent. Someone else's entry, and one that does not exist, are the same: not found. */
	@Transactional("notificationsTx")
	public void markRead(UUID entryId) {
		if (!repository.markRead(CurrentActor.require().userId(), entryId, clock.instant())) {
			throw new NotFound("Notification not found.");
		}
	}

	@Transactional("notificationsTx")
	public void markAllRead() {
		repository.markAllRead(CurrentActor.require().userId(), clock.instant());
	}

	/** Run on a timer. */
	@Transactional("notificationsTx")
	public int purgeOld() {
		return repository.deleteOlderThan(clock.instant().minus(Duration.ofDays(properties.retentionDays())));
	}
}
