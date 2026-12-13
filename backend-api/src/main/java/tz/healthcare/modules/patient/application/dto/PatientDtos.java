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

	public record ConsentView(String purpose, String status, String noticeVersion, java.time.Instant capturedAt) {
	}

	public record ConsentCommand(String purpose, boolean granted, String noticeVersion) {
	}

	public record AddDependantCommand(String legalName, LocalDate dateOfBirth, String relationship) {
	}

	/** A dependant without name or date of birth; those are read through the audited identity route. */
	public record DependantView(java.util.UUID id, String patientId, String relationship, String authorityStatus,
			String accessScope, LocalDate validUntil, String status, boolean inForce) {
	}

	public record DependantIdentityView(String legalName, LocalDate dateOfBirth) {
	}

	/** The identity vault contents, shown only to the patient who owns them. */
	public record PatientIdentityView(String legalName, LocalDate dateOfBirth, String phone) {
	}
}
