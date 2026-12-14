package tz.healthcare.modules.appointment.application.service;

import java.time.Clock;
import java.time.Duration;
import java.util.Map;

import org.slf4j.Logger;
import org.slf4j.LoggerFactory;
import org.springframework.stereotype.Component;
import org.springframework.transaction.annotation.Transactional;

import tz.healthcare.modules.appointment.domain.repository.AppointmentRepository;
import tz.healthcare.shared.audit.AuditEntry;
import tz.healthcare.shared.audit.AuditOutcome;
import tz.healthcare.shared.audit.AuditRecorder;
import tz.healthcare.shared.ports.NotificationSink;

/**
 * Hands outbox rows to the notifications module (HCP-ARCH-003 section 31.7). Delivery is at least once and the inbox
 * ignores a repeat, so a crash between delivering and marking a row sent only causes a harmless second delivery. A row
 * that keeps failing is parked as dead and counted in the audit trail; it never blocks the rows behind it.
 */
@Component
public class OutboxRelay {

	private static final Logger log = LoggerFactory.getLogger(OutboxRelay.class);
	private static final int BATCH = 100;
	private static final String SOURCE = "appointments";

	private final AppointmentRepository repository;
	private final NotificationSink sink;
	private final AuditRecorder audit;
	private final AppointmentProperties properties;
	private final Clock clock = Clock.systemUTC();

	OutboxRelay(AppointmentRepository repository, NotificationSink sink, AuditRecorder audit,
			AppointmentProperties properties) {
		this.repository = repository;
		this.sink = sink;
		this.audit = audit;
		this.properties = properties;
	}

	/** Delivers one batch. Returns how many rows were delivered. */
	@Transactional("appointmentsTx")
	public int deliverPending() {
		int sent = 0;
		int dead = 0;
		for (var row : repository.claimPending(BATCH)) {
			try {
				sink.deliver(row.recipientUserId(), row.kind(), row.appointmentId(), SOURCE, row.id());
				repository.markSent(row.id(), clock.instant());
				sent++;
			}
			catch (RuntimeException ex) {
				// Only the row id and the kind of failure are logged: never the recipient or anything about the visit.
				log.warn("Notification outbox row {} failed ({})", row.id(), ex.getClass().getSimpleName());
				if (repository.markFailed(row.id(), properties.outboxMaxAttempts())) {
					dead++;
				}
			}
		}
		if (dead > 0) {
			audit.record(AuditEntry.of("NOTIFICATION_DEAD_LETTER", AuditOutcome.FAILURE, null, "outbox", null,
					Map.of("count", String.valueOf(dead))));
		}
		return sent;
	}

	/** Removes delivered rows after a week; dead rows stay until someone looks at them. */
	@Transactional("appointmentsTx")
	public int purgeDelivered() {
		return repository.purgeSent(clock.instant().minus(Duration.ofDays(7)));
	}
}
