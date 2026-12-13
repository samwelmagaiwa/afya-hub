package tz.healthcare.modules.professional.domain.model;

import java.time.Instant;
import java.util.UUID;

import tz.healthcare.modules.professional.domain.enums.LookupOutcome;
import tz.healthcare.modules.professional.domain.enums.Profession;
import tz.healthcare.shared.model.Jurisdiction;

/** A recorded question to a regulator adapter. A submission must reference one that belongs to the submitter. */
public record RegistryLookup(UUID id, UUID userId, Profession profession, Jurisdiction jurisdiction,
		String authorityCode, String numberEnc, String numberBlindIndex, LookupOutcome outcome, Instant expiresAt,
		Instant usedAt) {

	public boolean isUsable(Instant now) {
		return usedAt == null && now.isBefore(expiresAt);
	}
}
