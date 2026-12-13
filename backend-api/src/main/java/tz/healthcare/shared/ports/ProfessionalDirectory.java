package tz.healthcare.shared.ports;

import java.util.Optional;
import java.util.UUID;

/**
 * Outbound port implemented by the professional registry. The facility registry uses it to learn whether a
 * user owns a professional profile, without reading another module's tables.
 */
public interface ProfessionalDirectory {

	Optional<ProfessionalRef> findByUser(UUID userId);

	record ProfessionalRef(UUID professionalId, UUID userId) {
	}
}
