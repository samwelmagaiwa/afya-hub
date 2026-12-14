package tz.healthcare.shared.ports;

import java.util.Optional;
import java.util.UUID;

/**
 * Outbound port implemented by the patient registry. The appointment module uses it to learn who a signed-in user is as
 * a patient, and whether a dependant may be booked for, without reading the patient tables. It returns references only:
 * never a name, phone, date of birth or identity document.
 */
public interface PatientDirectory {

	/** The active patient profile of a user, if they have one. */
	Optional<PatientRef> findByUser(UUID userId);

	/** A dependant of this guardian whose authority is in force today; empty for anyone else's dependant. */
	Optional<DependantRef> findDependant(UUID guardianPatientId, UUID dependantId);

	record PatientRef(UUID patientId, String publicId) {
	}

	record DependantRef(UUID dependantId, String publicId, String relationship) {
	}
}
