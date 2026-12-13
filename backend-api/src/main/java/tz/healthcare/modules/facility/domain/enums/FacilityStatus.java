package tz.healthcare.modules.facility.domain.enums;

/**
 * Facility verification state. Expired, suspended, rejected or unverified facilities block new regulated bookings
 * (HCP-CLIN-002 section 6). Only a verification officer moves a facility to VERIFIED.
 */
public enum FacilityStatus {
	SUBMITTED, VERIFIED, REJECTED, SUSPENDED
}
