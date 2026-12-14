package tz.healthcare.shared.model;

/**
 * Everything a notification can say. An entry carries one of these and the id of the thing it is about, never text, so
 * no name, time or address can reach an inbox, a log or a lock screen (docs/security/PHASE3B_THREAT_MODEL.md D2).
 */
public enum NotificationKind {
	APPOINTMENT_REQUESTED, APPOINTMENT_CONFIRMED, APPOINTMENT_DECLINED, APPOINTMENT_CANCELLED, APPOINTMENT_EXPIRED,
	APPOINTMENT_RESCHEDULE_REQUESTED, APPOINTMENT_RESCHEDULED, APPOINTMENT_CHECKED_IN, APPOINTMENT_PROVIDER_ARRIVED,
	APPOINTMENT_PAYMENT_REQUIRED, APPOINTMENT_PAID, APPOINTMENT_REMINDER;

	/** What kind of thing the entry is about; clients fetch it through its own authorised endpoint. */
	public String subjectType() {
		return "APPOINTMENT";
	}
}
