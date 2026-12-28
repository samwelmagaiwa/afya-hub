package tz.healthcare.shared.model;

/**
 * Everything a notification can say. An entry carries one of these and the id of the thing it is about, never text, so
 * no name, time or address can reach an inbox, a log or a lock screen (docs/security/PHASE3B_THREAT_MODEL.md D2).
 */
public enum NotificationKind {
	APPOINTMENT_REQUESTED, APPOINTMENT_CONFIRMED, APPOINTMENT_DECLINED, APPOINTMENT_CANCELLED, APPOINTMENT_EXPIRED,
	APPOINTMENT_RESCHEDULE_REQUESTED, APPOINTMENT_RESCHEDULED, APPOINTMENT_CHECKED_IN, APPOINTMENT_PROVIDER_ARRIVED,
	APPOINTMENT_PAYMENT_REQUIRED, APPOINTMENT_PAID, APPOINTMENT_REMINDER,
	/** Payouts (docs/security/PHASE5C_THREAT_MODEL.md C4): the subject is the payout, or the professional for the destination. */
	PAYOUT_ACCOUNT_CHANGE_PENDING, PAYOUT_ACCOUNT_CHANGED, PAYOUT_ACCOUNT_CHANGE_CANCELLED, PAYOUT_SUCCEEDED, PAYOUT_FAILED,
	PAYOUT_REJECTED,
	/** Results (docs/security/PHASE7D_THREAT_MODEL.md): the subject is the referral. */
	LAB_RESULT_READY, LAB_RESULT_CRITICAL, LAB_CRITICAL_UNACKNOWLEDGED, IMAGING_RESULT_READY, IMAGING_RESULT_CRITICAL,
	IMAGING_CRITICAL_UNACKNOWLEDGED;

	/** What kind of thing the entry is about; clients fetch it through its own authorised endpoint. */
	public String subjectType() {
		if (name().startsWith("LAB_")) {
			return "LAB_ORDER";
		}
		if (name().startsWith("IMAGING_")) {
			return "IMAGING_ORDER";
		}
		return name().startsWith("PAYOUT_ACCOUNT") ? "PAYOUT_ACCOUNT" : name().startsWith("PAYOUT") ? "PAYOUT" : "APPOINTMENT";
	}
}
