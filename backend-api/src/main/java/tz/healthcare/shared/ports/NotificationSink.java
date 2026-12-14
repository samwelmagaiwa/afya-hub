package tz.healthcare.shared.ports;

import java.util.UUID;

/**
 * Outbound port implemented by the notifications module. A module that has something to tell a user writes an outbox row
 * in its own transaction and a relay hands it to this port. Delivery is at least once: the same (source, sourceId) can
 * arrive again and must change nothing.
 */
public interface NotificationSink {

	/**
	 * @param kind     one of the names of {@code NotificationKind}; anything else is refused
	 * @param source   the module that produced it, for example {@code appointments}
	 * @param sourceId that module's outbox row id
	 * @return true if a new entry was created, false if this delivery had already been made
	 * @throws IllegalArgumentException for an unknown kind
	 */
	boolean deliver(UUID recipientUserId, String kind, UUID subjectId, String source, long sourceId);
}
