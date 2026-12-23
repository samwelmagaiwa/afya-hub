package tz.healthcare.modules.payment.application.port;

import java.time.Instant;
import java.time.LocalDate;
import java.util.List;
import java.util.Optional;

import tz.healthcare.modules.payment.domain.model.StatementLine;

/**
 * Outbound port for a licensed payment provider (architecture section 5.2). A provider is replaced without touching
 * the booking or payment rules. Refunds, disputes and statements are asked of the provider here too.
 * Nothing a callback says is trusted: success is confirmed with {@link #queryStatus} before money is booked.
 */
public interface PaymentProvider {

	/** Upper-case code stored on every intent, for example {@code SANDBOX}. */
	String code();

	/** Opens a charge at the provider and returns the provider's reference for it. */
	String createCharge(String merchantReference, long amount, String currency);

	/** Asks the provider what happened to a charge; the answer to rely on. */
	ProviderStatus queryStatus(String providerReference);

	/** True only if the signature header proves that this provider sent exactly this body at about this time. */
	boolean verifySignature(String signatureHeader, byte[] body, Instant now);

	/** Reads a callback body into the fields the platform needs; empty if it is not in the provider's format. */
	Optional<CallbackEvent> parse(byte[] body);

	/**
	 * Asks the provider to send money back for a charge and returns the provider's reference for the refund. The merchant
	 * reference is the idempotency key: asking again with the same one must not refund twice.
	 */
	String createRefund(String merchantRefundReference, String providerReference, long amount, String currency);

	/**
	 * Sends money to a professional's mobile-money number and returns the provider's reference for the payout. The merchant
	 * reference is the idempotency key: asking again with the same one must not pay twice. {@code destination} is the full
	 * number, used for this call only; it must never be logged or stored by the caller.
	 */
	String createPayout(String merchantPayoutReference, String destination, long amount, String currency);

	/** Asks the provider what happened to a payout; the answer to rely on. */
	ProviderStatus queryPayout(String providerPayoutReference);

	/** Asks the provider what happened to a refund; the answer to rely on. */
	ProviderStatus queryRefund(String providerRefundReference);

	/** Asks the provider for the state of a dispute; the answer to rely on. */
	DisputeState queryDispute(String providerDisputeId);

	/** The provider's statement for one UTC day: charges, refunds, chargebacks and payouts that it booked that day. */
	List<StatementLine> fetchStatement(LocalDate day);

	enum ProviderStatus {
		PENDING, SUCCEEDED, FAILED, UNKNOWN
	}

	enum DisputeState {
		OPEN, WON, LOST, UNKNOWN
	}

	/**
	 * {@code type} is {@code PAYMENT}, {@code REFUND}, {@code DISPUTE} or {@code PAYOUT}. {@code merchantReference} is the platform's
	 * reference for the payment (or, for a refund or a payout, for that refund or payout). {@code referenceId} is the provider's dispute id for a
	 * dispute and absent otherwise. {@code claimedStatus} is what the callback says (SUCCEEDED, FAILED, OPENED, WON, LOST or
	 * OTHER): a claim, not a fact.
	 */
	record CallbackEvent(String eventId, String type, String merchantReference, String referenceId, String claimedStatus,
			long amount, String currency) {
	}
}
