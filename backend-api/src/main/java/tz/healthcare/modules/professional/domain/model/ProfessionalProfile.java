package tz.healthcare.modules.professional.domain.model;

import java.time.Instant;
import java.util.UUID;

import tz.healthcare.modules.professional.domain.enums.Profession;
import tz.healthcare.modules.professional.domain.enums.ProfessionalStatus;
import tz.healthcare.shared.model.Jurisdiction;

/** The professional's profile. Source facts about the registration live in {@link ProfessionalRegistration}. */
public record ProfessionalProfile(UUID id, UUID userId, Profession profession, Jurisdiction jurisdiction,
		String displayName, String qualificationSummary, ProfessionalStatus status, boolean duplicateClaim,
		Instant submittedAt, Instant decidedAt) {
}
