package tz.healthcare.modules.patient.application.service;

import java.time.LocalDate;
import java.time.ZoneId;
import java.util.Optional;
import java.util.UUID;

import org.springframework.stereotype.Service;
import org.springframework.transaction.annotation.Transactional;

import tz.healthcare.modules.patient.domain.repository.DependantRepository;
import tz.healthcare.modules.patient.domain.repository.PatientRepository;
import tz.healthcare.shared.ports.PatientDirectory;

/**
 * What the appointment module may learn about a patient: a reference and nothing else. A dependant is found only
 * through the guardian's own patient id, so one guardian can never book for another guardian's dependant.
 */
@Service
class PatientDirectoryService implements PatientDirectory {

	private static final ZoneId LOCAL = ZoneId.of("Africa/Dar_es_Salaam");

	private final PatientRepository patients;
	private final DependantRepository dependants;

	PatientDirectoryService(PatientRepository patients, DependantRepository dependants) {
		this.patients = patients;
		this.dependants = dependants;
	}

	@Override
	@Transactional(value = "patientsTx", readOnly = true)
	public Optional<PatientRef> findByUser(UUID userId) {
		return patients.findByUserId(userId).filter(p -> "ACTIVE".equals(p.status()))
				.map(p -> new PatientRef(p.id(), p.publicId()));
	}

	@Override
	@Transactional(value = "patientsTx", readOnly = true)
	public Optional<DependantRef> findDependant(UUID guardianPatientId, UUID dependantId) {
		LocalDate today = LocalDate.now(LOCAL);
		return dependants.find(guardianPatientId, dependantId).filter(d -> d.isInForce(today))
				.map(d -> new DependantRef(d.id(), d.publicId(), d.relationship()));
	}

	@Override
	@Transactional(value = "patientsTx", readOnly = true)
	public Optional<UUID> accountOf(UUID patientId) {
		return patients.findUserId(patientId);
	}
}
