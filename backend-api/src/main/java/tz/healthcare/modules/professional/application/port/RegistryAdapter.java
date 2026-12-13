package tz.healthcare.modules.professional.application.port;

import tz.healthcare.modules.professional.domain.enums.LookupOutcome;
import tz.healthcare.modules.professional.domain.enums.Profession;
import tz.healthcare.shared.model.Jurisdiction;

/**
 * Outbound port to a regulator's registry (HCP-ARCH-003 section 5.1). Implementations live in the integration
 * layer, one per authority, and only exist once the authority has given written API access. Any failure must be
 * reported as UNAVAILABLE, NOT_AUTHORIZED or CONTRACT_ERROR, never as a match.
 */
public interface RegistryAdapter {

	LookupOutcome lookup(String authorityCode, String registrationNumber, Profession profession, Jurisdiction jurisdiction);
}
