package tz.healthcare.modules.appointment.application.service;

import java.util.Optional;
import java.util.UUID;

import org.springframework.stereotype.Service;
import org.springframework.transaction.annotation.Transactional;

import tz.healthcare.modules.appointment.domain.repository.AppointmentRepository;
import tz.healthcare.shared.ports.AppointmentDirectory;

/** Lets the encounters module look an appointment up by id. It decides nothing: the caller checks who may see it. */
@Service
public class AppointmentDirectoryService implements AppointmentDirectory {

	private final AppointmentRepository repository;

	AppointmentDirectoryService(AppointmentRepository repository) {
		this.repository = repository;
	}

	@Override
	@Transactional(value = "appointmentsTx", readOnly = true)
	public Optional<AppointmentRef> find(UUID appointmentId) {
		return repository.find(appointmentId).map(a -> new AppointmentRef(a.id(), a.patientId(), a.subjectId(),
				a.subjectPublicId(), a.subjectRelationship(), a.professionalId(), a.facilityId(), a.providerName(),
				a.family().name(), a.mode().name(), a.status().name(), a.startsAt(), a.endsAt()));
	}
}
