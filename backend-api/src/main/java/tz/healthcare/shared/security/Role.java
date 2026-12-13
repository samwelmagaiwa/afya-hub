package tz.healthcare.shared.security;

/**
 * Global platform roles (HCP-PRD-001 section 5). Patient and professional are not roles: they are derived
 * from owning a profile, and every endpoint for them is "own record only". Facility roles are scoped to one
 * facility through its membership table. Roles are granted only by a platform administrator.
 */
public enum Role {
	PLATFORM_ADMIN,
	VERIFICATION_OFFICER,
	CLINICAL_REVIEWER,
	SUPPORT_AGENT,
	COMPLIANCE_OFFICER,
	DPO_SECURITY_OFFICER
}
