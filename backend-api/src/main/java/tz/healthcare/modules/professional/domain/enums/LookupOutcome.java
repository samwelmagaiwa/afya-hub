package tz.healthcare.modules.professional.domain.enums;

/** Result of asking a regulator adapter about a registration number (HCP-ARCH-003 section 5.1). */
public enum LookupOutcome {
	MATCH_ACTIVE, MATCH_INACTIVE, NO_MATCH, AMBIGUOUS, UNAVAILABLE, NOT_AUTHORIZED, CONTRACT_ERROR
}
