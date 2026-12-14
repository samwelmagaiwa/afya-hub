package tz.healthcare.modules.notification.domain.repository;

import java.time.Instant;
import java.util.List;
import java.util.UUID;

import tz.healthcare.modules.notification.domain.model.InboxEntry;

/** Outbound port for the inbox. Every read and change is keyed by the owner's user id. */
public interface InboxRepository {

	/** Adds the entry unless this (source, sourceId) was delivered before. True if it was added. */
	boolean addOnce(InboxEntry entry, String source, long sourceId);

	List<InboxEntry> findByUser(UUID userId, boolean unreadOnly, int limit);

	long countUnread(UUID userId);

	/** Marks the user's own entry read if it is not already. False if the user has no such entry. */
	boolean markRead(UUID userId, UUID entryId, Instant at);

	int markAllRead(UUID userId, Instant at);

	/** Removes entries older than the cut-off. Returns how many. */
	int deleteOlderThan(Instant cutoff);
}
