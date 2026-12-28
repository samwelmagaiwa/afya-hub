package tz.healthcare.modules.telehealth.infrastructure.integration;

import java.time.Duration;

import io.agora.media.AccessToken2;

/**
 * Builds an Agora AccessToken2 with Agora's published token builder, never by hand (ADR-007). Nothing is logged: the
 * certificate and the token are both secrets.
 */
class AgoraTokenSigner {

	private static final long MAX_UID = 0xFFFF_FFFFL;

	/** Join, publish audio and publish video, for one participant number in one channel, all expiring together. */
	String sign(String appId, String appCertificate, String channel, long uid, Duration lifetime) {
		// Agora reads participant number 0 as "any number", which would unbind the token from its holder.
		if (uid < 1 || uid > MAX_UID) {
			throw new IllegalArgumentException("A join token needs one participant number");
		}
		int seconds = Math.toIntExact(lifetime.toSeconds());
		if (seconds < 1) {
			throw new IllegalArgumentException("A join token needs a lifetime");
		}
		var rtc = new AccessToken2.ServiceRtc(channel, Long.toString(uid));
		rtc.addPrivilegeRtc(AccessToken2.PrivilegeRtc.PRIVILEGE_JOIN_CHANNEL, seconds);
		rtc.addPrivilegeRtc(AccessToken2.PrivilegeRtc.PRIVILEGE_PUBLISH_AUDIO_STREAM, seconds);
		rtc.addPrivilegeRtc(AccessToken2.PrivilegeRtc.PRIVILEGE_PUBLISH_VIDEO_STREAM, seconds);
		var token = new AccessToken2(appId, appCertificate, seconds);
		token.addService(rtc);
		try {
			String signed = token.build();
			// The builder answers with an empty string, not an error, when it dislikes the identifiers.
			if (signed.isEmpty()) {
				throw new IllegalStateException("The join token could not be built");
			}
			return signed;
		}
		catch (IllegalStateException e) {
			throw e;
		}
		catch (Exception e) {
			throw new IllegalStateException("The join token could not be built", e);
		}
	}
}
