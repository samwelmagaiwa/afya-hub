package tz.healthcare.modules.followup.domain.enums;

/** What the clinician did after reading the answers. A fixed set: the platform records the step, it does not decide it. */
public enum ReviewAction {
	NO_FURTHER_ACTION, BOOK_VISIT, PHONE_CALL_MADE, SENT_TO_EMERGENCY_CARE
}
