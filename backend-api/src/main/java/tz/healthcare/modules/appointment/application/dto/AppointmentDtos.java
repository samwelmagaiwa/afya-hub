package tz.healthcare.modules.appointment.application.dto;

import java.time.Instant;
import java.util.List;
import java.util.UUID;

import tz.healthcare.modules.appointment.domain.model.Appointment;
import tz.healthcare.modules.appointment.domain.model.Price;
import tz.healthcare.modules.appointment.domain.model.Slot;

/**
 * What the API returns. Allow-lists, not entities: no patient id, user id or internal key leaves the module. The people
 * on an appointment are shown by public reference only.
 */
public final class AppointmentDtos {

	private AppointmentDtos() {
	}

	/**
	 * The price breakdown shown before confirmation (PRD section 13). Whole shillings. The platform fee and taxes are
	 * not charged yet and show as zero; the total is always the sum of the lines.
	 */
	public record PriceView(long serviceAmount, long travelAmount, long consumablesAmount, long platformFeeAmount,
			long taxAmount, long totalAmount, String currency) {

		public static PriceView of(Price p) {
			return new PriceView(p.service(), p.travel(), p.consumables(), 0, 0, p.total(), Price.CURRENCY);
		}
	}

	/** A slot as its owner sees it. {@code state} is OPEN, BOOKED or WITHDRAWN. */
	public record ProviderSlotView(UUID id, UUID facilityId, String family, String mode, String equipmentModel,
			Instant startsAt, Instant endsAt, String state, PriceView price) {

		public static ProviderSlotView of(Slot s, boolean booked) {
			String state = "WITHDRAWN".equals(s.status()) ? "WITHDRAWN" : booked ? "BOOKED" : "OPEN";
			return new ProviderSlotView(s.id(), s.facilityId(), s.family().name(), s.mode().name(), s.equipmentModel(),
					s.startsAt(), s.endsAt(), state, PriceView.of(s.price()));
		}
	}

	/** A slot a patient can book. */
	public record OpenSlotView(UUID id, UUID facilityId, String facilityName, String family, String mode,
			String equipmentModel, Instant startsAt, Instant endsAt, PriceView price) {
	}

	public record SubjectView(String publicId, String relationship) {
	}

	/**
	 * An appointment as one of its two parties sees it. {@code visitAddress} is set only for a live home visit and only
	 * when the caller is the booking patient or the assigned provider.
	 */
	public record AppointmentView(UUID id, String status, String statusReason, Instant startsAt, Instant endsAt,
			String family, String mode, String equipmentModel, UUID providerId, String providerName, UUID facilityId,
			String facilityName, String facilityAddress, SubjectView subject, String visitAddress, UUID rescheduledFrom,
			Instant createdAt, Instant updatedAt, PriceView price, Instant paymentDueAt) {

		public static AppointmentView of(Appointment a, String visitAddress) {
			return new AppointmentView(a.id(), a.status().name(), a.statusReason(), a.startsAt(), a.endsAt(),
					a.family().name(), a.mode().name(), a.equipmentModel(), a.professionalId(), a.providerName(),
					a.facilityId(), a.facilityName(), a.facilityAddress(),
					new SubjectView(a.subjectPublicId(), a.subjectRelationship()), visitAddress, a.rescheduledFrom(),
					a.createdAt(), a.updatedAt(), PriceView.of(a.price()), a.paymentDueAt());
		}
	}

	/** What a facility's staff see: enough to find the person at the desk, nothing more. */
	public record FacilityAppointmentView(UUID id, String status, Instant startsAt, Instant endsAt, String family,
			String mode, String providerName, String subjectPublicId) {

		public static FacilityAppointmentView of(Appointment a) {
			return new FacilityAppointmentView(a.id(), a.status().name(), a.startsAt(), a.endsAt(), a.family().name(),
					a.mode().name(), a.providerName(), a.subjectPublicId());
		}
	}

	public record SlotPage(List<OpenSlotView> items) {
	}

	public record PublishCommand(UUID facilityId, String family, String mode, String equipmentModel, Instant startsAt,
			Instant endsAt, Integer slotMinutes, Long serviceAmount, Long travelAmount, Long consumablesAmount) {
	}

	/**
	 * {@code acknowledgedEquipment} and {@code visitAddress} are for home visits only. {@code acknowledgedTotalAmount} is
	 * the total the patient was shown: required for a priced slot and refused if it differs from the slot's price.
	 */
	public record BookCommand(UUID slotId, UUID dependantId, String acknowledgedEquipment, String visitAddress,
			Long acknowledgedTotalAmount) {
	}

	/** Move to another slot of the same provider. The address of a home visit is carried over, not asked again. */
	public record RescheduleCommand(UUID slotId, String acknowledgedEquipment) {
	}
}
