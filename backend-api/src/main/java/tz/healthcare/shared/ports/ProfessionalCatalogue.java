package tz.healthcare.shared.ports;

import java.util.Collection;
import java.util.List;
import java.util.UUID;

/**
 * Outbound port implemented by the professional registry. Discovery uses it to keep only professionals who may be
 * shown to the public: profile verified, registration verified and active, and not past its end date. It returns the
 * fields that may be shown and nothing else: no registration number, no qualification text, no user id.
 */
public interface ProfessionalCatalogue {

	/** Of the given professionals, those who may be shown, optionally of one profession (a name, or null). */
	List<Discoverable> findDiscoverable(Collection<UUID> professionalIds, String professionCode);

	record Discoverable(UUID professionalId, String displayName, String professionCode, String jurisdiction) {
	}
}
