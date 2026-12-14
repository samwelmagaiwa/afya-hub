package tz.healthcare.modules.encounter.domain.model;

import java.time.Instant;
import java.util.UUID;

import tz.healthcare.modules.encounter.domain.enums.RecordType;

/** A signed clinical record. {@code bodyEnc} is the encrypted text; the record is never changed after it is written. */
public record ClinicalRecord(UUID id, UUID encounterId, RecordType type, String bodyEnc, UUID authorProfessionalId,
		String authorName, UUID amendsRecordId, Instant signedAt) {
}
