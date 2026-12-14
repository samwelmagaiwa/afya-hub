package tz.healthcare.modules.encounter.application.dto;

import java.time.Instant;
import java.util.List;
import java.util.UUID;

import tz.healthcare.modules.encounter.domain.model.Encounter;

/** What the API returns: allow-lists, never the stored row. No internal id, name or contact detail. */
public final class EncounterDtos {

	private EncounterDtos() {
	}

	public record Subject(String publicId, String relationship) {
	}

	public record EncounterView(UUID id, UUID appointmentId, String status, Instant startedAt, Instant completedAt,
			String family, String mode, String providerName, UUID facilityId, Subject subject) {

		public static EncounterView of(Encounter e) {
			return new EncounterView(e.id(), e.appointmentId(), e.status().name(), e.startedAt(), e.completedAt(),
					e.family(), e.mode(), e.providerName(), e.facilityId(),
					new Subject(e.subjectPublicId(), e.subjectRelationship()));
		}
	}

	public record RecordView(UUID id, String type, String body, String authorName, UUID amendsRecordId,
			Instant signedAt) {
	}

	public record RecordList(List<RecordView> items) {
	}

	public record AddRecordCommand(String type, String body, UUID amendsRecordId) {
	}

	/** {@code created} is false when the appointment already had its encounter. */
	public record Started(EncounterView encounter, boolean created) {
	}
}
