package tz.healthcare.modules.telehealth.domain.enums;

/** How a session ended. The clinician records one of the first four; the platform records the others. */
public enum SessionOutcome {
	COMPLETED, NEEDS_IN_PERSON, TECHNICAL_FAILURE, NOT_HELD, APPOINTMENT_CHANGED, WINDOW_CLOSED, PROVIDER_INELIGIBLE;

	public boolean recordedByClinician() {
		return this == COMPLETED || this == NEEDS_IN_PERSON || this == TECHNICAL_FAILURE || this == NOT_HELD;
	}

	/** Care was given or a clinical judgement made, so the patient's identity must have been checked (T5). */
	public boolean needsIdentityCheck() {
		return this == COMPLETED || this == NEEDS_IN_PERSON;
	}
}
