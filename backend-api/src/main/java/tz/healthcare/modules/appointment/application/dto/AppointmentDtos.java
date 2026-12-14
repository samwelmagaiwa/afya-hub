package tz.healthcare.modules.appointment.application.dto;

import java.time.Instant;
import java.util.List;
import java.util.UUID;

import tz.healthcare.modules.appointment.domain.model.Appointment;
import tz.healthcare.modules.appointment.domain.model.Slot;

/**
 * What the API returns. Allow-lists, not entities: no patient id, user id or internal key leaves the module. The people
 * on an appointment are shown by public reference only.
 */
public final class AppointmentDtos {

	private AppointmentDtos() {
	}

	/** A slot as its owner sees it. {@code state} is OPEN, BOOKED or WITHDRAWN. */
	public record ProviderSlotView(UUID id, UUID facilityId, String family, String mode, Instant startsAt,
			Instant endsAt, String state) {

		public static ProviderSlotView of(Slot s, boolean booked) {
			String state = "WITHDRAWN".equals(s.status()) ? "WITHDRAWN" : booked ? "BOOKED" : "OPEN";
			return new ProviderSlotView(s.id(), s.facilityId(), s.family().name(), s.mode().name(), s.startsAt(),
					s.endsAt(), state);
		}
	}

	/** A slot a patient can book. */
	public record OpenSlotView(UUID id, UUID facilityId, String facilityName, String family, String mode,
			Instant startsAt, Instant endsAt) {
	}

	public record SubjectView(String publicId, String relationship) {
	}

	public record AppointmentView(UUID id, String status, String statusReason, Instant startsAt, Instant endsAt,
			String family, String mode, UUID providerId, String providerName, UUID facilityId, String facilityName,
			String facilityAddress, SubjectView subject, Instant createdAt, Instant updatedAt) {

		public static AppointmentView of(Appointment a) {
			return new AppointmentView(a.id(), a.status().name(), a.statusReason(), a.startsAt(), a.endsAt(),
					a.family().name(), a.mode().name(), a.professionalId(), a.providerName(), a.facilityId(),
					a.facilityName(), a.facilityAddress(), new SubjectView(a.subjectPublicId(), a.subjectRelationship()),
					a.createdAt(), a.updatedAt());
		}
	}

	public record SlotPage(List<OpenSlotView> items) {
	}

	public record PublishCommand(UUID facilityId, String family, String mode, Instant startsAt, Instant endsAt,
			Integer slotMinutes) {
	}

	public record BookCommand(UUID slotId, UUID dependantId) {
	}
}
