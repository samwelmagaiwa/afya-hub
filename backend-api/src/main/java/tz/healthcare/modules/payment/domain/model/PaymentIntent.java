package tz.healthcare.modules.payment.domain.model;

import java.time.Instant;
import java.util.UUID;

import tz.healthcare.modules.payment.domain.enums.PaymentStatus;

/**
 * A request to collect money for one appointment. The amounts are a snapshot of the appointment's price and never
 * change. {@code payerUserId} is the account that booked, the only one who may read it. No card, phone or bank detail is
 * held. {@code followUp} is set when money arrived that the appointment no longer needs ({@code REFUND_REQUIRED}).
 */
public record PaymentIntent(UUID id, UUID appointmentId, UUID payerUserId, UUID patientId, UUID professionalId,
		String provider, String merchantReference, String providerReference, String invoiceNumber, long serviceAmount,
		long travelAmount, long consumablesAmount, long platformFeeAmount, long taxAmount, long totalAmount,
		String currency, PaymentStatus status, String followUp, Instant createdAt, Instant updatedAt, Instant expiresAt,
		Instant settledAt) {
}
