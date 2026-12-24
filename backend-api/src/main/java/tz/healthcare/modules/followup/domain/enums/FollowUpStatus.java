package tz.healthcare.modules.followup.domain.enums;

/** What a follow-up is now. Derived from facts and the clock, never stored (docs/security/PHASE7A_THREAT_MODEL.md F6). */
public enum FollowUpStatus {
	SCHEDULED, DUE, RESPONDED, NEEDS_REVIEW, REVIEWED, MISSED, CANCELLED
}
