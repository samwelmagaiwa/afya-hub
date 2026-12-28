package tz.healthcare.modules.telehealth.infrastructure.integration;

import java.time.Duration;

import tz.healthcare.modules.telehealth.application.port.VideoProvider;

/** The Agora adapter: tokens signed on this server, removal through Agora's REST API. No recording operation exists. */
class AgoraVideoProvider implements VideoProvider {

	private final AgoraProperties properties;
	private final AgoraTokenSigner signer;
	private final AgoraChannelControl control;

	AgoraVideoProvider(AgoraProperties properties, AgoraTokenSigner signer) {
		this.properties = properties;
		this.signer = signer;
		var agora = properties.agora();
		this.control = properties.canEject()
				? new AgoraChannelControl(agora.apiBaseUrl(), agora.appId(), agora.customerId(), agora.customerSecret())
				: null;
	}

	@Override
	public boolean available() {
		return true;
	}

	@Override
	public String appId() {
		return properties.agora().appId();
	}

	@Override
	public String joinToken(String channel, long uid, Duration lifetime) {
		return signer.sign(properties.agora().appId(), properties.agora().appCertificate(), channel, uid, lifetime);
	}

	@Override
	public void ban(String channel, Long uid, Duration duration) {
		if (control == null) {
			// Development waiver: the order stays pending and ends when the token it guards against has expired.
			throw new VideoProviderException("Removal is not configured");
		}
		control.ban(channel, uid, duration);
	}
}
