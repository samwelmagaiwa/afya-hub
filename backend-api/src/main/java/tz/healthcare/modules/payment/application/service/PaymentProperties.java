package tz.healthcare.modules.payment.application.service;

import org.springframework.boot.context.properties.ConfigurationProperties;
import org.springframework.boot.context.properties.bind.DefaultValue;

/**
 * Settings of the payments module. The sandbox provider is for development and tests: it is off unless switched on and
 * then needs a webhook secret of at least 32 characters from the environment, never from code
 * (docs/security/PHASE5A_THREAT_MODEL.md D5).
 */
@ConfigurationProperties(prefix = "afya.payments")
public record PaymentProperties(@DefaultValue Sandbox sandbox, @DefaultValue("30") int intentMinutes,
		@DefaultValue("60") int sweepSeconds) {

	public PaymentProperties {
		if (intentMinutes < 5 || intentMinutes > 240 || sweepSeconds < 5) {
			throw new IllegalArgumentException("afya.payments settings are out of range");
		}
	}

	/** The secret is left out of the text form, so it cannot reach a log through a printed setting. */
	public record Sandbox(@DefaultValue("false") boolean enabled, @DefaultValue("") String webhookSecret) {

		@Override
		public String toString() {
			return "Sandbox[enabled=" + enabled + ", webhookSecret=<hidden>]";
		}
	}
}
