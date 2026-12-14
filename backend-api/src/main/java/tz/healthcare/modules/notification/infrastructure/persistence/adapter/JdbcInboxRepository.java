package tz.healthcare.modules.notification.infrastructure.persistence.adapter;

import java.sql.ResultSet;
import java.sql.SQLException;
import java.sql.Timestamp;
import java.time.Instant;
import java.util.List;
import java.util.UUID;

import org.springframework.beans.factory.annotation.Qualifier;
import org.springframework.jdbc.core.simple.JdbcClient;
import org.springframework.stereotype.Repository;

import tz.healthcare.modules.notification.domain.model.InboxEntry;
import tz.healthcare.modules.notification.domain.repository.InboxRepository;

/** The inbox on the notifications module's own database role. All values are bound parameters. */
@Repository
class JdbcInboxRepository implements InboxRepository {

	private static final String COLUMNS = "id, user_id, kind, subject_type, subject_id, created_at, read_at";

	private final JdbcClient jdbc;

	JdbcInboxRepository(@Qualifier("notificationsJdbc") JdbcClient jdbc) {
		this.jdbc = jdbc;
	}

	@Override
	public boolean addOnce(InboxEntry e, String source, long sourceId) {
		return jdbc.sql("INSERT INTO notifications.inbox (id, user_id, kind, subject_type, subject_id, source, source_id, created_at) "
				+ "VALUES (:id, :u, :k, :t, :s, :src, :sid, :at) ON CONFLICT (source, source_id) DO NOTHING")
				.param("id", e.id()).param("u", e.userId()).param("k", e.kind()).param("t", e.subjectType())
				.param("s", e.subjectId()).param("src", source).param("sid", sourceId)
				.param("at", Timestamp.from(e.createdAt())).update() == 1;
	}

	@Override
	public List<InboxEntry> findByUser(UUID userId, boolean unreadOnly, int limit) {
		return jdbc.sql("SELECT " + COLUMNS + " FROM notifications.inbox WHERE user_id = :u "
				+ "AND (:all OR read_at IS NULL) ORDER BY created_at DESC, id LIMIT :limit")
				.param("u", userId).param("all", !unreadOnly).param("limit", limit)
				.query((rs, n) -> entry(rs)).list();
	}

	@Override
	public long countUnread(UUID userId) {
		return jdbc.sql("SELECT count(*) FROM notifications.inbox WHERE user_id = :u AND read_at IS NULL")
				.param("u", userId).query(Long.class).single();
	}

	@Override
	public boolean markRead(UUID userId, UUID entryId, Instant at) {
		// Matches on owner and id together; an entry that is already read still counts as the user's own.
		return jdbc.sql("UPDATE notifications.inbox SET read_at = COALESCE(read_at, :at) WHERE id = :id AND user_id = :u")
				.param("at", Timestamp.from(at)).param("id", entryId).param("u", userId).update() == 1;
	}

	@Override
	public int markAllRead(UUID userId, Instant at) {
		return jdbc.sql("UPDATE notifications.inbox SET read_at = :at WHERE user_id = :u AND read_at IS NULL")
				.param("at", Timestamp.from(at)).param("u", userId).update();
	}

	@Override
	public int deleteOlderThan(Instant cutoff) {
		return jdbc.sql("DELETE FROM notifications.inbox WHERE created_at < :c").param("c", Timestamp.from(cutoff)).update();
	}

	private static InboxEntry entry(ResultSet rs) throws SQLException {
		Timestamp read = rs.getTimestamp("read_at");
		return new InboxEntry(rs.getObject("id", UUID.class), rs.getObject("user_id", UUID.class), rs.getString("kind"),
				rs.getString("subject_type"), rs.getObject("subject_id", UUID.class),
				rs.getTimestamp("created_at").toInstant(), read == null ? null : read.toInstant());
	}
}
