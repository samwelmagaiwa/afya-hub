package tz.healthcare.shared.security;

/**
 * Global platform roles (HCP-PRD-001 section 5). Patient and professional are not roles: they are derived
 * from owning a profile, and every endpoint for them is "own record only". Facility roles are scoped to one
 * facility through its membership table. Roles are granted only by a platform administrator.
 */
public enum Role {
	/** Manages the admin tier only. No clinical, audit or verification rights. */
	SUPER_ADMIN,
	PLATFORM_ADMIN,
	VERIFICATION_OFFICER,
	CLINICAL_REVIEWER,
	SUPPORT_AGENT,
	COMPLIANCE_OFFICER,
	DPO_SECURITY_OFFICER;

	/** True for the roles that run the platform itself: only a super admin may grant, remove or suspend them. */
	public boolean adminTier() {
		return this == SUPER_ADMIN || this == PLATFORM_ADMIN;
	}
}
