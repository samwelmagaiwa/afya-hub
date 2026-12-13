package tz.healthcare.modules.professional.domain.model;

import java.time.LocalDate;

import tz.healthcare.modules.professional.domain.enums.ProfessionalStatus;

/**
 * Whether a professional may be offered for booking. Computed at read time from status and licence end date, so a
 * licence that has lapsed stops counting even if no job has run (fail closed, HCP-CLIN-002 section 17).
 */
public final class Eligibility {

	private Eligibility() {
	}

	public static boolean isBookable(ProfessionalProfile profile, ProfessionalRegistration registration, LocalDate today) {
		return profile.status() == ProfessionalStatus.VERIFIED
				&& registration.verified()
				&& "ACTIVE".equals(registration.normalizedStatus())
				&& registration.validTo() != null
				&& !registration.validTo().isBefore(today);
	}
}
