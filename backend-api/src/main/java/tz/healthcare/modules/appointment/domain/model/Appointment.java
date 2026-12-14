package tz.healthcare.modules.appointment.domain.model;

import java.time.Instant;
import java.util.UUID;

import tz.healthcare.modules.appointment.domain.enums.AppointmentStatus;
import tz.healthcare.shared.model.ServiceFamily;
import tz.healthcare.shared.model.ServiceMode;

/**
 * One appointment. It names people only by reference ({@code subjectPublicId}); no name, phone or date of birth is
 * held. Provider and facility names are public facts copied at booking. The two user ids say who to notify and are never
 * returned. {@code visitAddressEnc} is the encrypted address of a home visit, erased when the appointment ends.
 */
public record Appointment(UUID id, UUID slotId, UUID patientId, UUID subjectId, String subjectPublicId,
		String subjectRelationship, UUID professionalId, UUID facilityId, String providerName, String facilityName,
		String facilityAddress, ServiceFamily family, ServiceMode mode, Instant startsAt, Instant endsAt,
		AppointmentStatus status, String statusReason, Instant createdAt, Instant updatedAt, UUID patientUserId,
		UUID providerUserId, String equipmentModel, String visitAddressEnc, UUID rescheduledFrom, int rescheduleCount,
		Price price, Instant paymentDueAt) {
}
