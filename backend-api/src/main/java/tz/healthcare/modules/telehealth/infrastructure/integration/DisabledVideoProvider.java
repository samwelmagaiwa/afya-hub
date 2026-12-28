package tz.healthcare.modules.telehealth.infrastructure.integration;

import java.time.Duration;

import tz.healthcare.modules.telehealth.application.port.VideoProvider;

/** Video visits are off: every route answers "not available", and nothing is ever sent anywhere. */
class DisabledVideoProvider implements VideoProvider {

	@Override
	public boolean available() {
		return false;
	}

	@Override
	public String appId() {
		throw new IllegalStateException("Video visits are off");
	}

	@Override
	public String joinToken(String channel, long uid, Duration lifetime) {
		throw new IllegalStateException("Video visits are off");
	}

	@Override
	public void ban(String channel, Long uid, Duration duration) {
		throw new VideoProviderException("Video visits are off");
	}
}
