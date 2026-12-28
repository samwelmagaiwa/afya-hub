package tz.healthcare.modules.telehealth.infrastructure.integration;

import java.time.Duration;

/**
 * Builds an Agora AccessToken2. Implemented only with Agora's published token builder, never by hand (ADR-007).
 */
public interface AgoraTokenSigner {

	/** Join, publish audio and publish video, for one participant number in one channel, all expiring together. */
	String sign(String appId, String appCertificate, String channel, long uid, Duration lifetime);
}
