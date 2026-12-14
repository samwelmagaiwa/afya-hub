package tz.healthcare.modules.clinical.domain.enums;

/** Why a prescription was cancelled. A code, not free text. {@code REPLACED} is set by the server only. */
public enum CancelReason {
	ENTERED_IN_ERROR, CLINICAL_CHANGE, PATIENT_REQUEST, REPLACED
}
