package tz.healthcare.modules.patient.domain.model;

import java.time.Instant;
import java.util.UUID;

/** The patient record that other modules will reference. Holds no name, phone or date of birth. */
public record PatientProfile(UUID id, UUID userId, String publicId, String preferredLanguage, String status,
		String privacyNoticeVersion, Instant privacyNoticeAcceptedAt) {
}
