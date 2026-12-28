package tz.healthcare.modules.telehealth.infrastructure.integration;

import static org.assertj.core.api.Assertions.assertThat;
import static org.assertj.core.api.Assertions.assertThatThrownBy;

import java.net.URI;
import java.time.Duration;

import org.junit.jupiter.api.Test;
import org.springframework.beans.factory.ObjectProvider;

import tz.healthcare.modules.telehealth.application.port.VideoProvider;
import tz.healthcare.modules.telehealth.application.port.VideoProvider.VideoProviderException;
import tz.healthcare.modules.telehealth.application.service.TelehealthProperties;
import tz.healthcare.modules.telehealth.infrastructure.integration.AgoraProperties.Agora;

/** Off by default, and never half configured. The values here are made up and sign nothing. */
class VideoProviderConfigurationTest {

	private static final String FAKE_APP_ID = "0".repeat(31) + "1";
	private static final String FAKE_CERTIFICATE = "f".repeat(32);
	private static final URI AGORA = URI.create("https://api.agora.io");

	private static Agora agora(String appId, String certificate, String customerId, String secret, URI url) {
		return new Agora(appId, certificate, customerId, secret, url);
	}

	private static ObjectProvider<AgoraTokenSigner> signer(AgoraTokenSigner signer) {
		return new ObjectProvider<>() {
			@Override
			public AgoraTokenSigner getIfAvailable() {
				return signer;
			}

			@Override
			public AgoraTokenSigner getObject() {
				return signer;
			}
		};
	}

	private static VideoProvider provider(AgoraProperties properties, AgoraTokenSigner signer) {
		return new VideoProviderConfiguration().videoProvider(properties, signer(signer));
	}

	@Test
	void switchedOff_needsNothing_andDoesNothing() {
		VideoProvider off = provider(new AgoraProperties(false, false, null), null);
		assertThat(off.available()).isFalse();
		assertThatThrownBy(() -> off.joinToken("c", 1, Duration.ofMinutes(1))).isInstanceOf(IllegalStateException.class);
		assertThatThrownBy(() -> off.ban("c", null, Duration.ofMinutes(1))).isInstanceOf(VideoProviderException.class);
	}

	@Test
	void switchedOn_refusesToStartWithoutTheCredentials() {
		assertThatThrownBy(() -> new AgoraProperties(true, false, null)).hasMessageContaining("AGORA_APP_ID");
		assertThatThrownBy(() -> new AgoraProperties(true, false,
				agora(FAKE_APP_ID, "change-me", "id", "secret", AGORA))).hasMessageContaining("AGORA_APP_CERTIFICATE")
				.hasMessageNotContaining("change-me");
		assertThatThrownBy(() -> new AgoraProperties(true, false, agora(FAKE_APP_ID, FAKE_CERTIFICATE, "", "", AGORA)))
				.hasMessageContaining("AGORA_CUSTOMER_ID");
		assertThatThrownBy(() -> new AgoraProperties(true, false,
				agora(FAKE_APP_ID, FAKE_CERTIFICATE, "id", "secret", URI.create("http://evil.example"))))
				.hasMessageContaining("https");
		assertThatThrownBy(() -> provider(new AgoraProperties(true, false,
				agora(FAKE_APP_ID, FAKE_CERTIFICATE, "id", "secret", AGORA)), null)).hasMessageContaining("token builder");
	}

	@Test
	void theDevelopmentWaiver_issuesTokensButCannotRemoveAnyone() {
		var properties = new AgoraProperties(true, true, agora(FAKE_APP_ID, FAKE_CERTIFICATE, null, null, AGORA));
		VideoProvider on = provider(properties, (app, certificate, channel, uid, lifetime) -> "signed:" + channel + ":" + uid);
		assertThat(on.available()).isTrue();
		assertThat(on.appId()).isEqualTo(FAKE_APP_ID);
		assertThat(on.joinToken("c", 7, Duration.ofMinutes(1))).isEqualTo("signed:c:7");
		assertThatThrownBy(() -> on.ban("c", null, Duration.ofMinutes(1))).isInstanceOf(VideoProviderException.class);
	}

	@Test
	void theCredentials_neverPrint() {
		assertThat(new AgoraProperties(false, false, agora(FAKE_APP_ID, FAKE_CERTIFICATE, "cid", "csecret", AGORA))
				.toString()).doesNotContain(FAKE_CERTIFICATE, "csecret");
	}

	@Test
	void aTokenMayNeverLiveLongerThanFifteenMinutes() {
		assertThat(new TelehealthProperties(null, null, null, null).tokenMinutes()).isEqualTo(10);
		assertThatThrownBy(() -> new TelehealthProperties(16, null, null, null)).isInstanceOf(IllegalStateException.class);
		assertThatThrownBy(() -> new TelehealthProperties(0, null, null, null)).isInstanceOf(IllegalStateException.class);
	}
}
