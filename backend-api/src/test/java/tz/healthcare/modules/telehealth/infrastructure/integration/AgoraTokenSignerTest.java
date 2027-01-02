package tz.healthcare.modules.telehealth.infrastructure.integration;

import static org.assertj.core.api.Assertions.assertThat;
import static org.assertj.core.api.Assertions.assertThatThrownBy;

import java.time.Duration;
import java.util.Map;

import org.junit.jupiter.api.Test;

import io.agora.media.AccessToken2;

/**
 * What a join token grants and to whom, read back with Agora's own parser. The identifiers are made up. That Agora's
 * servers accept and enforce a token is not something a test here can show (ADR-007, live checks).
 */
class AgoraTokenSignerTest {

	private static final String APP_ID = "0".repeat(31) + "1";
	private static final String CERTIFICATE = "f".repeat(32);
	// Above 2^31, where a signed 32-bit number would turn negative.
	private static final long UID = 4_000_000_000L;

	private final AgoraTokenSigner signer = new AgoraTokenSigner();

	private static AccessToken2 parse(String token) {
		var parsed = new AccessToken2();
		assertThat(parsed.parse(token)).isTrue();
		return parsed;
	}

	@Test
	void grantsJoinAudioAndVideo_toOneNumberInOneChannel_andNothingElse() {
		var token = parse(signer.sign(APP_ID, CERTIFICATE, "channel-a", UID, Duration.ofMinutes(10)));

		assertThat(token.appId).isEqualTo(APP_ID);
		assertThat(token.expire).isEqualTo(600);
		assertThat(token.services).containsOnlyKeys(AccessToken2.SERVICE_TYPE_RTC);
		var rtc = (AccessToken2.ServiceRtc) token.services.get(AccessToken2.SERVICE_TYPE_RTC);
		assertThat(rtc.getChannelName()).isEqualTo("channel-a");
		assertThat(rtc.getUid()).isEqualTo("4000000000");
		// 1 join, 2 publish audio, 3 publish video. No data stream (4).
		assertThat(rtc.getPrivileges())
				.isEqualTo(Map.of((short) 1, 600, (short) 2, 600, (short) 3, 600));
	}

	@Test
	void isSignedWithTheCertificate() throws Exception {
		String signed = signer.sign(APP_ID, CERTIFICATE, "channel-a", UID, Duration.ofMinutes(10));

		// Signing the same contents again gives the same token only with the same certificate.
		var again = parse(signed);
		again.appCert = CERTIFICATE;
		assertThat(again.build()).isEqualTo(signed);
		again.appCert = "e".repeat(32);
		assertThat(again.build()).isNotEqualTo(signed);
	}

	@Test
	void refusesATokenThatWouldNotBeBoundOrWouldNotExpire() {
		for (long uid : new long[] { 0, -1, 1L << 32 }) {
			assertThatThrownBy(() -> signer.sign(APP_ID, CERTIFICATE, "c", uid, Duration.ofMinutes(1)))
					.isInstanceOf(IllegalArgumentException.class);
		}
		assertThatThrownBy(() -> signer.sign(APP_ID, CERTIFICATE, "c", 1, Duration.ZERO))
				.isInstanceOf(IllegalArgumentException.class);
		assertThatThrownBy(() -> signer.sign("not-an-app-id", CERTIFICATE, "c", 1, Duration.ofMinutes(1)))
				.isInstanceOf(IllegalStateException.class).hasMessageNotContaining(CERTIFICATE);
	}
}
