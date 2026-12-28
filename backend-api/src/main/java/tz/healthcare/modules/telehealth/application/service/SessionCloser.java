package tz.healthcare.modules.telehealth.application.service;

import java.time.Clock;
import java.time.Duration;
import java.time.Instant;
import java.util.Map;
import java.util.UUID;

import org.springframework.stereotype.Component;

import tz.healthcare.modules.telehealth.domain.enums.SessionOutcome;
import tz.healthcare.modules.telehealth.domain.enums.Side;
import tz.healthcare.modules.telehealth.domain.model.TeleSession;
import tz.healthcare.modules.telehealth.domain.repository.TelehealthRepository;
import tz.healthcare.shared.audit.AuditEntry;
import tz.healthcare.shared.audit.AuditOutcome;
import tz.healthcare.shared.audit.AuditRecorder;

/**
 * The one way a session ends, whoever ends it: state, erased media key, order to close the channel, event and audit, in
 * the caller's transaction, which must already hold the session's row lock.
 */
@Component
class SessionCloser {

	private final TelehealthRepository repository;
	private final AuditRecorder audit;
	private final TelehealthProperties properties;
	private final Clock clock = Clock.systemUTC();

	SessionCloser(TelehealthRepository repository, AuditRecorder audit, TelehealthProperties properties) {
		this.repository = repository;
		this.audit = audit;
		this.properties = properties;
	}

	void close(TeleSession s, SessionOutcome outcome, boolean identityConfirmed, Side side, UUID actorUserId) {
		Instant now = clock.instant();
		repository.markEnded(s.id(), outcome, identityConfirmed, now);
		repository.orderRevocation(s.id(), s.channel(), null, now, tokensDeadBy(now));
		repository.appendEvent(s.id(), "ENDED", side, actorUserId, outcome.name(), now);
		audit.record(AuditEntry.of("TELEHEALTH_SESSION_ENDED", AuditOutcome.SUCCESS, actorUserId, "telehealthSession",
				s.id().toString(), Map.of("outcome", outcome.name(), "by", side.name())));
	}

	/** No token issued before {@code now} is valid after this. */
	Instant tokensDeadBy(Instant now) {
		return now.plus(Duration.ofMinutes(properties.tokenMinutes()));
	}
}
