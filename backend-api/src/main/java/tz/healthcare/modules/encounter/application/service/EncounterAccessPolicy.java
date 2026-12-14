package tz.healthcare.modules.encounter.application.service;

import org.springframework.stereotype.Component;

import tz.healthcare.modules.encounter.domain.model.Encounter;
import tz.healthcare.shared.error.DomainExceptions.Forbidden;
import tz.healthcare.shared.ports.PatientDirectory;
import tz.healthcare.shared.security.AccessMatrix;
import tz.healthcare.shared.security.Actor;
import tz.healthcare.shared.security.Permission;

/**
 * The one place that decides who has a care relationship with an encounter: its responsible professional (verified and
 * current now) or the patient it is about, including a guardian while their authority over the dependant is in force.
 * Everyone else, every staff role included, has none.
 */
@Component
class EncounterAccessPolicy {

	enum Reader {
		PROVIDER, PATIENT
	}

	private final ClinicianAccess clinicians;
	private final PatientDirectory patients;

	EncounterAccessPolicy(ClinicianAccess clinicians, PatientDirectory patients) {
		this.clinicians = clinicians;
		this.patients = patients;
	}

	/** Who the caller is in relation to this encounter, or null if they have no business with it. */
	Reader readerOf(Actor actor, Encounter e) {
		try {
			var clinician = clinicians.require(actor, Permission.PATIENT_RECORD_READ_ASSIGNED);
			if (clinician.professionalId().equals(e.professionalId())) {
				return Reader.PROVIDER;
			}
		}
		catch (Forbidden notAClinician) {
			// not a current professional: try as the patient
		}
		if (!AccessMatrix.of("PATIENT").contains(Permission.PATIENT_RECORD_READ_OWN)) {
			return null;
		}
		var patient = patients.findByUser(actor.userId());
		if (patient.isEmpty() || !patient.get().patientId().equals(e.patientId())) {
			return null;
		}
		// A dependant's record stays readable only while the guardian's authority over them is in force.
		boolean own = e.subjectId().equals(e.patientId());
		return own || patients.findDependant(e.patientId(), e.subjectId()).isPresent() ? Reader.PATIENT : null;
	}
}
