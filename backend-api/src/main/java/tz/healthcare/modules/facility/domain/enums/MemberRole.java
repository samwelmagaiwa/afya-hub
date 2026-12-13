package tz.healthcare.modules.facility.domain.enums;

public enum MemberRole {
	/** The person who registered the facility; exactly one active owner per facility. */
	OWNER,
	/** Manages the facility profile, branches, licences and staff. */
	ADMIN,
	/** Assigned operational tasks only. */
	STAFF
}
