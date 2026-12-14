package tz.healthcare.modules.notification.application.dto;

import java.time.Instant;
import java.util.List;
import java.util.UUID;

import tz.healthcare.modules.notification.domain.model.InboxEntry;

/** What the API returns: an allow-list, never the stored row. */
public final class NotificationDtos {

	private NotificationDtos() {
	}

	public record EntryView(UUID id, String kind, String subjectType, UUID subjectId, Instant createdAt, boolean read) {

		public static EntryView of(InboxEntry e) {
			return new EntryView(e.id(), e.kind(), e.subjectType(), e.subjectId(), e.createdAt(), e.readAt() != null);
		}
	}

	/** {@code unread} counts all unread entries, not only those on this page. */
	public record InboxPage(List<EntryView> items, long unread) {
	}
}
