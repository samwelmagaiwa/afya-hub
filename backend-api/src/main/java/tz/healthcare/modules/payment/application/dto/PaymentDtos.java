package tz.healthcare.modules.payment.application.dto;

import java.time.Instant;
import java.util.UUID;

import tz.healthcare.modules.payment.domain.model.PaymentIntent;

/** What the API returns: allow-lists, never entities. No payer id, patient id or internal key leaves the module. */
public final class PaymentDtos {

	private PaymentDtos() {
	}

	/** The breakdown on the invoice; the total is always the sum of the lines. */
	public record AmountsView(long serviceAmount, long travelAmount, long consumablesAmount, long platformFeeAmount,
			long taxAmount, long totalAmount, String currency) {
	}

	/**
	 * A payment intent and its invoice record (not a tax invoice). {@code paymentReference} is the provider's reference
	 * for the charge. {@code followUp} is {@code REFUND_REQUIRED} when money arrived that the appointment cannot use.
	 */
	public record PaymentView(UUID id, UUID appointmentId, String status, String invoiceNumber, AmountsView amounts,
			String provider, String paymentReference, Instant expiresAt, Instant createdAt, Instant settledAt,
			String followUp) {

		public static PaymentView of(PaymentIntent i) {
			return new PaymentView(i.id(), i.appointmentId(), i.status().name(), i.invoiceNumber(),
					new AmountsView(i.serviceAmount(), i.travelAmount(), i.consumablesAmount(), i.platformFeeAmount(),
							i.taxAmount(), i.totalAmount(), i.currency()),
					i.provider(), i.providerReference(), i.expiresAt(), i.createdAt(), i.settledAt(), i.followUp());
		}
	}
}
