package tz.healthcare.modules.telehealth.application.port;

import java.time.Duration;

/**
 * The video provider, behind an adapter (HCP-ARCH-003 section 25; ADR-007). It has no operation that records, on
 * purpose (threat model T9). Implementations never log a token, a key or a credential.
 */
public interface VideoProvider {

	/** False when video visits are switched off. */
	boolean available();

	/** The public project identifier the app needs. Not a secret. */
	String appId();

	/**
	 * A token for one participant number in one channel, with the right to join and to publish audio and video, that
	 * stops working after {@code lifetime}.
	 */
	String joinToken(String channel, long uid, Duration lifetime);

	/**
	 * Removes one participant, or everybody when {@code uid} is null, and keeps them out for {@code duration}.
	 *
	 * @throws VideoProviderException if the provider did not accept the order; the caller retries
	 */
	void ban(String channel, Long uid, Duration duration);

	class VideoProviderException extends RuntimeException {
		private static final long serialVersionUID = 1L;

		public VideoProviderException(String message) {
			super(message);
		}

		public VideoProviderException(String message, Throwable cause) {
			super(message, cause);
		}
	}
}
