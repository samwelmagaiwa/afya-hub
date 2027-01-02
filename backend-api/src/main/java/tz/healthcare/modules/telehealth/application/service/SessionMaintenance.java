package tz.healthcare.modules.telehealth.application.service;

import java.time.Clock;
import java.time.Duration;
import java.time.Instant;
import java.util.List;
import java.util.Map;
import java.util.UUID;

import org.slf4j.Logger;
import org.slf4j.LoggerFactory;
import org.springframework.beans.factory.annotation.Qualifier;
import org.springframework.stereotype.Service;
import org.springframework.transaction.PlatformTransactionManager;
import org.springframework.transaction.support.TransactionTemplate;

import tz.healthcare.modules.telehealth.application.port.VideoProvider;
import tz.healthcare.modules.telehealth.domain.enums.SessionOutcome;
import tz.healthcare.modules.telehealth.domain.enums.Side;
import tz.healthcare.modules.telehealth.domain.model.Revocation;
import tz.healthcare.modules.telehealth.domain.model.TeleSession;
import tz.healthcare.modules.telehealth.domain.repository.TelehealthRepository;
import tz.healthcare.shared.audit.AuditEntry;
import tz.healthcare.shared.audit.AuditOutcome;
import tz.healthcare.shared.audit.AuditRecorder;
import tz.healthcare.shared.ports.AppointmentDirectory;

/**
 * What happens without anybody asking (threat model T8): sessions that no longer qualify are ended, and pending
 * revocation orders are sent to the video provider. The provider is called outside any database transaction.
 */
@Service
public class SessionMaintenance {

	private static final Logger log = LoggerFactory.getLogger(SessionMaintenance.class);
	private static final int SWEEP_LIMIT = 500;
	private static final int REVOCATION_BATCH = 20;
	/** Added to the ban so that clock differences never let a token outlive it. */
	private static final Duration BAN_MARGIN = Duration.ofSeconds(60);

	private final TelehealthRepository repository;
	private final AppointmentDirectory appointments;
	private final SessionRules rules;
	private final SessionCloser closer;
	private final VideoProvider video;
	private final AuditRecorder audit;
	private final TransactionTemplate tx;
	private final Clock clock = Clock.systemUTC();

	SessionMaintenance(TelehealthRepository repository, AppointmentDirectory appointments, SessionRules rules,
			SessionCloser closer, VideoProvider video, AuditRecorder audit,
			@Qualifier("telehealthTx") PlatformTransactionManager transactions) {
		this.repository = repository;
		this.appointments = appointments;
		this.rules = rules;
		this.closer = closer;
		this.video = video;
		this.audit = audit;
		this.tx = new TransactionTemplate(transactions);
	}

	/** Ends open sessions whose appointment changed, whose window closed or whose professional lost the right. */
	public int endSessionsThatNoLongerQualify() {
		List<UUID> open = tx.execute(status -> repository.openSessionIds(SWEEP_LIMIT));
		int ended = 0;
		for (UUID id : open) {
			try {
				ended += Boolean.TRUE.equals(tx.execute(status -> endIfDisqualified(id))) ? 1 : 0;
			}
			catch (RuntimeException ex) {
				log.error("Could not check a video session", ex);
			}
		}
		return ended;
	}

	private boolean endIfDisqualified(UUID id) {
		TeleSession s = repository.findForUpdate(id).filter(TeleSession::open).orElse(null);
		if (s == null) {
			return false;
		}
		var appointment = appointments.find(s.appointmentId()).orElse(null);
		SessionOutcome why = null;
		if (appointment == null || !rules.openVisitMayContinue(appointment)) {
			why = SessionOutcome.APPOINTMENT_CHANGED;
		}
		else if (clock.instant().isAfter(rules.closesAt(appointment.endsAt()))) {
			why = SessionOutcome.WINDOW_CLOSED;
		}
		else if (!rules.professionalMayConduct(s.professionalId())) {
			why = SessionOutcome.PROVIDER_INELIGIBLE;
		}
		if (why == null) {
			return false;
		}
		closer.close(s, why, false, Side.SYSTEM, null);
		return true;
	}

	/** Sends due revocation orders. A refused one stays pending until the last token it guards against has expired. */
	public int deliverRevocations() {
		Instant now = clock.instant();
		List<Revocation> due = tx.execute(status -> repository.claimDueRevocations(now, REVOCATION_BATCH));
		int accepted = 0;
		for (Revocation r : due) {
			if (!r.expiresAt().isAfter(clock.instant())) {
				finish(r, false);
				continue;
			}
			try {
				video.ban(r.channel(), r.uid(), Duration.between(clock.instant(), r.expiresAt()).plus(BAN_MARGIN));
				finish(r, true);
				accepted++;
			}
			catch (VideoProvider.VideoProviderException ex) {
				// The message is ours and names no credential, channel or token.
				log.warn("Revocation attempt {} was not accepted: {}", r.attempts(), ex.getMessage());
			}
		}
		return accepted;
	}

	private void finish(Revocation r, boolean accepted) {
		tx.executeWithoutResult(status -> {
			repository.finishRevocation(r.id(), accepted, clock.instant());
			if (!accepted) {
				audit.record(AuditEntry.of("TELEHEALTH_REVOCATION_EXPIRED", AuditOutcome.FAILURE, null,
						"telehealthSession", r.sessionId().toString(), Map.of("attempts", String.valueOf(r.attempts()))));
			}
		});
	}
}
