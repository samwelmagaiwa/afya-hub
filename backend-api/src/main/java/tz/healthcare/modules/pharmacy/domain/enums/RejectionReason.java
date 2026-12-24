package tz.healthcare.modules.pharmacy.domain.enums;

/** Why a pharmacist turned a prescription away. A closed set: no free text about a patient is collected. */
public enum RejectionReason {
	OUT_OF_STOCK, NEEDS_PRESCRIBER_CLARIFICATION, SAFETY_CONCERN, OTHER
}
