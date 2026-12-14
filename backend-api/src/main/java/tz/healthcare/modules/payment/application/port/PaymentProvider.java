package tz.healthcare.modules.payment.application.port;

import java.time.Instant;
import java.util.Optional;

/**
 * Outbound port for a licensed payment provider (architecture section 5.2). A provider is replaced without touching
 * the booking or payment rules. Refunds and statement reconciliation join this interface in the next slice.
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

	enum ProviderStatus {
		PENDING, SUCCEEDED, FAILED, UNKNOWN
	}

	/** {@code claimedStatus} is what the callback says (SUCCEEDED, FAILED or OTHER): a claim, not a fact. */
	record CallbackEvent(String eventId, String merchantReference, String claimedStatus, long amount, String currency) {
	}
}
