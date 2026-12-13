package tz.healthcare.modules.professional.domain.enums;

/**
 * Where a professional's application stands. Only a verification officer's decision moves a profile to VERIFIED;
 * a regulator outage, a timeout or an ambiguous answer never does (fail closed, HCP-CLIN-002 section 3).
 */
public enum ProfessionalStatus {
	SUBMITTED, INFO_REQUESTED, VERIFIED, REJECTED, SUSPENDED;

	public boolean awaitsDecision() {
		return this == SUBMITTED;
	}

	public boolean canRespond() {
		return this == INFO_REQUESTED;
	}
}
