package tz.healthcare.modules.patient.application.dto;

import java.time.LocalDate;

/** Data carried in and out of the patient registry use cases. */
public final class PatientDtos {

	private PatientDtos() {
	}

	public record RegisterPatientCommand(String legalName, LocalDate dateOfBirth, String phone,
			String preferredLanguage, String privacyNoticeVersion) {
	}

	/** The profile: the public Patient ID and settings, nothing identifying. */
	public record PatientProfileView(String patientId, String preferredLanguage, String status) {
	}

	/** The identity vault contents, shown only to the patient who owns them. */
	public record PatientIdentityView(String legalName, LocalDate dateOfBirth, String phone) {
	}
}
