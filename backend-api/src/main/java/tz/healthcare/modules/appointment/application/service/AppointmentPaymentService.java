package tz.healthcare.modules.appointment.application.service;

import java.time.Clock;
import java.time.Instant;
import java.util.Map;
import java.util.Optional;
import java.util.UUID;

import org.springframework.stereotype.Service;
import org.springframework.transaction.annotation.Transactional;

import tz.healthcare.modules.appointment.domain.enums.AppointmentStatus;
import tz.healthcare.modules.appointment.domain.repository.AppointmentRepository;
import tz.healthcare.shared.audit.AuditEntry;
import tz.healthcare.shared.audit.AuditOutcome;
import tz.healthcare.shared.audit.AuditRecorder;
import tz.healthcare.shared.model.NotificationKind;
import tz.healthcare.shared.ports.AppointmentPayments;

/**
 * What the payments module may ask of the appointment module: the facts a payment needs, and the confirmation that a
 * verified payment causes. A payment confirms an appointment only while it is waiting for it and has not started
 * (docs/security/PHASE5A_THREAT_MODEL.md D3, D7, D13).
 */
@Service
public class AppointmentPaymentService implements AppointmentPayments {

	private static final java.util.Set<AppointmentStatus> PAID_ALREADY = java.util.Set.of(AppointmentStatus.CONFIRMED,
			AppointmentStatus.CHECKED_IN, AppointmentStatus.IN_PROGRESS, AppointmentStatus.COMPLETED);

	private final AppointmentRepository repository;
	private final AuditRecorder audit;
	private final Clock clock = Clock.systemUTC();

	AppointmentPaymentService(AppointmentRepository repository, AuditRecorder audit) {
		this.repository = repository;
		this.audit = audit;
	}

	@Override
	@Transactional(value = "appointmentsTx", readOnly = true)
	public Optional<Payable> findPayable(UUID appointmentId) {
		return repository.find(appointmentId).map(a -> new Payable(a.id(), a.patientId(), a.professionalId(),
				a.status().name(), a.price().service(), a.price().travel(), a.price().consumables(), a.paymentDueAt(),
				a.startsAt(), repository.completedAt(a.id()).orElse(null)));
	}

	@Override
	@Transactional("appointmentsTx")
	public Result markPaid(UUID appointmentId) {
		var found = repository.find(appointmentId);
		if (found.isEmpty()) {
			return Result.NOT_PAYABLE;
		}
		var a = found.get();
		if (PAID_ALREADY.contains(a.status())) {
			return Result.PAID;
		}
		Instant now = clock.instant();
		if (a.status() != AppointmentStatus.AWAITING_PAYMENT || !a.startsAt().isAfter(now)) {
			return Result.NOT_PAYABLE;
		}
		if (!repository.transition(appointmentId, java.util.Set.of(AppointmentStatus.AWAITING_PAYMENT),
				AppointmentStatus.CONFIRMED, null, now)) {
			// Someone moved it in between: report what it is now.
			return repository.find(appointmentId).map(x -> PAID_ALREADY.contains(x.status()) ? Result.PAID : Result.NOT_PAYABLE)
					.orElse(Result.NOT_PAYABLE);
		}
		repository.appendHistory(appointmentId, AppointmentStatus.AWAITING_PAYMENT, AppointmentStatus.CONFIRMED, "SYSTEM",
				null, null, now);
		repository.enqueue(a.patientUserId(), NotificationKind.APPOINTMENT_CONFIRMED, appointmentId, now);
		repository.enqueue(a.providerUserId(), NotificationKind.APPOINTMENT_PAID, appointmentId, now);
		audit.record(AuditEntry.of("APPOINTMENT_PAID", AuditOutcome.SUCCESS, null, "appointment", appointmentId.toString(),
				Map.of("source", "payment")));
		return Result.PAID;
	}
}
