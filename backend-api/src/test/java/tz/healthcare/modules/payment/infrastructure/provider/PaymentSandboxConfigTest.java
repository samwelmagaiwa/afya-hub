package tz.healthcare.modules.payment.infrastructure.provider;

import static org.assertj.core.api.Assertions.assertThat;
import static org.assertj.core.api.Assertions.assertThatThrownBy;

import java.time.Instant;

import org.junit.jupiter.api.Test;

import tz.healthcare.modules.payment.application.service.PaymentProperties;
import tz.healthcare.modules.payment.application.service.PaymentProperties.Sandbox;

/** The sandbox refuses to start with a weak or missing secret, and does not print it (threat model D5, P15). */
class PaymentSandboxConfigTest {

	private static PaymentProperties with(String secret) {
		return new PaymentProperties(new Sandbox(true, secret), 30, 60, true, 3, 3600, 7, null);
	}

	@Test
	void aShortOrMissingSecretFailsStartup() {
		for (String secret : new String[] { null, "", "short", "x".repeat(31) }) {
			assertThatThrownBy(() -> new SandboxPaymentProvider(with(secret), null, null)).isInstanceOf(IllegalStateException.class)
					.hasMessageContaining("32 characters");
		}
		assertThat(new SandboxPaymentProvider(with("x".repeat(32)), null, null).code()).isEqualTo("SANDBOX");
	}

	@Test
	void theSecretIsNotInTheTextForm() {
		String secret = "s".repeat(40);
		assertThat(with(secret).toString()).doesNotContain(secret);
		assertThat(with(secret).sandbox().toString()).doesNotContain(secret).contains("hidden");
	}

	@Test
	void signaturesAreStrict() throws Exception {
		SandboxPaymentProvider p = new SandboxPaymentProvider(with("k".repeat(40)), null, null);
		byte[] body = "{\"a\":1}".getBytes();
		Instant now = Instant.now();
		assertThat(p.verifySignature(null, body, now)).isFalse();
		assertThat(p.verifySignature("t=1,v1=zz", body, now)).isFalse();
		assertThat(p.verifySignature("x".repeat(500), body, now)).isFalse();
		assertThat(p.verifySignature("t=" + now.getEpochSecond() + ",v1=" + "a".repeat(64), body, now)).isFalse();
	}
}
