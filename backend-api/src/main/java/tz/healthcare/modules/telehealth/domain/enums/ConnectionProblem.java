package tz.healthcare.modules.telehealth.domain.enums;

/** A fixed list: a client never sends free text about a session (threat model T10). */
public enum ConnectionProblem {
	NETWORK_LOST, RECONNECTED, CAMERA_UNAVAILABLE, MICROPHONE_UNAVAILABLE, PERMISSION_DENIED, JOIN_FAILED
}
