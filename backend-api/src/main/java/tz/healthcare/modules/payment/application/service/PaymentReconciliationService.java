package tz.healthcare.modules.payment.application.service;

import java.time.Clock;
import java.time.Instant;
import java.util.Map;
import java.util.Set;

import org.springframework.stereotype.Service;
import org.springframework.transaction.annotation.Transactional;

import tz.healthcare.modules.payment.domain.enums.PaymentStatus;
import tz.healthcare.modules.payment.domain.model.PaymentIntent;
import tz.healthcare.modules.payment.domain.repository.PaymentRepository;
import tz.healthcare.modules.payment.domain.repository.RefundRepository;
import tz.healthcare.shared.audit.AuditEntry;
import tz.healthcare.shared.audit.AuditOutcome;
import tz.healthcare.shared.audit.AuditRecorder;
import tz.healthcare.shared.ports.AppointmentPayments;

/**
 * The sweep that keeps payments and appointments in line (threat model D9): live intents past their time, or whose
 * appointment is no longer waiting, expire; successful intents whose appointment was cancelled or expired are flagged
 * for a refund. It asks the appointment module through a port and never reads its tables. Safe to run on several
 * instances at once: every change is conditional.
 */
@Service
public class PaymentReconciliationService {

	private static final int BATCH = 200;
	private static final Set<String> CLOSED = Set.of("CANCELLED", "EXPIRED", "MISSING");

	public record Summary(int expired, int refundsFlagged) {
	}

	private final PaymentRepository repository;
	private final RefundRepository refunds;
	private final AppointmentPayments appointments;
	private final AuditRecorder audit;
	private final Clock clock = Clock.systemUTC();

	PaymentReconciliationService(PaymentRepository repository, RefundRepository refunds, AppointmentPayments appointments,
			AuditRecorder audit) {
		this.repository = repository;
		this.refunds = refunds;
		this.appointments = appointments;
		this.audit = audit;
	}

	@Transactional("paymentsTx")
	public Summary sweep() {
		Instant now = clock.instant();
		int expired = 0;
		for (PaymentIntent i : repository.findLiveExpired(now, BATCH)) {
			expired += expire(i, "TIME_LIMIT", now) ? 1 : 0;
		}
		for (PaymentIntent i : repository.findLive(BATCH)) {
			String status = appointments.findPayable(i.appointmentId()).map(AppointmentPayments.Payable::status).orElse("MISSING");
			if (!"AWAITING_PAYMENT".equals(status)) {
				expired += expire(i, "APPOINTMENT_CLOSED", now) ? 1 : 0;
			}
		}
		int flagged = 0;
		for (PaymentIntent i : repository.findSucceededToReconcile(BATCH)) {
			String status = appointments.findPayable(i.appointmentId()).map(AppointmentPayments.Payable::status).orElse("MISSING");
			boolean moneyLeft = refunds.summary(i.id()).refundable(i.totalAmount()) > 0;
			if (CLOSED.contains(status) && !moneyLeft) {
				// Already refunded, or lost in a dispute: nothing to send back.
				repository.touchReconciled(i.id(), now);
			}
			else if (CLOSED.contains(status)) {
				if (repository.setFollowUp(i.id(), "REFUND_REQUIRED")) {
					flagged++;
					audit.record(AuditEntry.of("PAYMENT_REFUND_REQUIRED", AuditOutcome.SUCCESS, null, "payment",
							i.id().toString(), Map.of("reason", "appointment-" + status.toLowerCase())));
				}
			}
			else {
				repository.touchReconciled(i.id(), now);
			}
		}
		return new Summary(expired, flagged);
	}

	private boolean expire(PaymentIntent i, String reason, Instant now) {
		if (!repository.transition(i.id(), PaymentStatus.EXPIRED.allowedFrom(), PaymentStatus.EXPIRED, now)) {
			return false;
		}
		repository.appendHistory(i.id(), i.status(), PaymentStatus.EXPIRED, "SYSTEM", reason, now);
		audit.record(AuditEntry.of("PAYMENT_EXPIRED", AuditOutcome.SUCCESS, null, "payment", i.id().toString(),
				Map.of("reason", reason)));
		return true;
	}
}
