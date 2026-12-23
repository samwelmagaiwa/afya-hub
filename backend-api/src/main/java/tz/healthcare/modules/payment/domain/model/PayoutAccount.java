package tz.healthcare.modules.payment.domain.model;

import java.time.Instant;
import java.util.UUID;

/**
 * A professional's payout destination: the active one, and a change that waits for its delay. The ciphertext and the blind
 * index are never shown; only the masks are.
 */
public record PayoutAccount(UUID professionalId, UUID userId, String activeCipher, String activeMask, String activeBlind,
		int activeVersion, Instant activeSince, String pendingCipher, String pendingMask, String pendingBlind,
		Instant pendingEffectiveAt, Instant createdAt, Instant updatedAt) {

	public boolean hasActive() {
		return activeCipher != null;
	}

	public boolean hasPending() {
		return pendingCipher != null;
	}
}
