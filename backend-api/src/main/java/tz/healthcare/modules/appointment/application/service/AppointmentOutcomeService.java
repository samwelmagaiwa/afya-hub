package tz.healthcare.modules.appointment.application.service;

import java.time.Clock;
import java.time.Instant;
import java.util.Map;
import java.util.Set;
import java.util.UUID;

import org.springframework.stereotype.Service;
import org.springframework.transaction.annotation.Transactional;

import tz.healthcare.modules.appointment.domain.enums.AppointmentStatus;
import tz.healthcare.modules.appointment.domain.repository.AppointmentRepository;
import tz.healthcare.shared.audit.AuditEntry;
import tz.healthcare.shared.audit.AuditOutcome;
import tz.healthcare.shared.audit.AuditRecorder;
import tz.healthcare.shared.model.ServiceMode;
import tz.healthcare.shared.ports.AppointmentOutcomes;

/**
 * Moves an appointment on behalf of the encounters module: in progress when the consultation starts, completed when it
 * ends. A consultation that took place completes the
 * appointment whatever the clock says; a cancelled, expired or no-show appointment is never turned into a completed one.
 */
@Service
public class AppointmentOutcomeService implements AppointmentOutcomes {

	private final AppointmentRepository repository;
	private final AuditRecorder audit;
	private final Clock clock = Clock.systemUTC();

	AppointmentOutcomeService(AppointmentRepository repository, AuditRecorder audit) {
		this.repository = repository;
		this.audit = audit;
	}

	@Override
	@Transactional("appointmentsTx")
	public boolean markCompleted(UUID appointmentId, UUID professionalId, UUID actorUserId) {
		var found = repository.find(appointmentId).filter(a -> a.professionalId().equals(professionalId));
		if (found.isEmpty()) {
			return false;
		}
		var appointment = found.get();
		if (appointment.status() == AppointmentStatus.COMPLETED) {
			return true;
		}
		if (!AppointmentStatus.COMPLETED.allowedFrom().contains(appointment.status())) {
			return false;
		}
		Instant now = clock.instant();
		if (!repository.transition(appointmentId, AppointmentStatus.COMPLETED.allowedFrom(), AppointmentStatus.COMPLETED,
				null, now)) {
			// Someone moved it in between: report what it is now.
			return repository.find(appointmentId).map(a -> a.status() == AppointmentStatus.COMPLETED).orElse(false);
		}
		repository.appendHistory(appointmentId, appointment.status(), AppointmentStatus.COMPLETED, "PROVIDER", actorUserId,
				null, now);
		audit.record(AuditEntry.of("APPOINTMENT_COMPLETED", AuditOutcome.SUCCESS, actorUserId, "appointment",
				appointmentId.toString(), Map.of("source", "encounter")));
		return true;
	}

	@Override
	@Transactional("appointmentsTx")
	public boolean markInProgress(UUID appointmentId, UUID professionalId, UUID actorUserId) {
		var found = repository.find(appointmentId).filter(a -> a.professionalId().equals(professionalId));
		if (found.isEmpty()) {
			return false;
		}
		var appointment = found.get();
		if (appointment.status() == AppointmentStatus.IN_PROGRESS) {
			return true;
		}
		// A home visit starts only after the provider's arrival was recorded; any other visit from confirmed or checked in.
		Set<AppointmentStatus> from = appointment.mode() == ServiceMode.HOME_VISIT ? Set.of(AppointmentStatus.CHECKED_IN)
				: AppointmentStatus.IN_PROGRESS.allowedFrom();
		if (!from.contains(appointment.status())) {
			return false;
		}
		Instant now = clock.instant();
		if (!repository.transition(appointmentId, from, AppointmentStatus.IN_PROGRESS, null, now)) {
			// Someone moved it in between: report what it is now.
			return repository.find(appointmentId).map(a -> a.status() == AppointmentStatus.IN_PROGRESS).orElse(false);
		}
		repository.appendHistory(appointmentId, appointment.status(), AppointmentStatus.IN_PROGRESS, "PROVIDER", actorUserId,
				null, now);
		audit.record(AuditEntry.of("APPOINTMENT_IN_PROGRESS", AuditOutcome.SUCCESS, actorUserId, "appointment",
				appointmentId.toString(), Map.of("source", "encounter")));
		return true;
	}
}
