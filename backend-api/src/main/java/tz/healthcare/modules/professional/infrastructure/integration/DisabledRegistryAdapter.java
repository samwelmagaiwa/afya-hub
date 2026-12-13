package tz.healthcare.modules.professional.infrastructure.integration;

import org.springframework.stereotype.Component;

import tz.healthcare.modules.professional.application.port.RegistryAdapter;
import tz.healthcare.modules.professional.domain.enums.LookupOutcome;
import tz.healthcare.modules.professional.domain.enums.Profession;
import tz.healthcare.shared.model.Jurisdiction;

/**
 * The only registry adapter in Phase 1. No regulator has given written API access, so this makes no network call and
 * reports NOT_AUTHORIZED, which routes every application to manual verification (HCP-CLIN-002 section 3). A real
 * adapter replaces it per authority once access, schema, sandbox and rate limits are agreed (HCP-CLIN-002 section 18).
 */
@Component
class DisabledRegistryAdapter implements RegistryAdapter {

	@Override
	public LookupOutcome lookup(String authorityCode, String registrationNumber, Profession profession,
			Jurisdiction jurisdiction) {
		return LookupOutcome.NOT_AUTHORIZED;
	}
}
