package tz.healthcare.modules.facility.domain.enums;

/**
 * How a professional works at a facility (HCP-PRD-001 section 7). The specification asks for a work arrangement but
 * does not list the values; these four are a working assumption to be confirmed by the product owner.
 */
public enum WorkArrangement {
	EMPLOYEE, CONTRACTOR, VISITING, LOCUM
}
