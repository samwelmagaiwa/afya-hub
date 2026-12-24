package tz.healthcare.modules.identity.infrastructure.integration;

import java.sql.Timestamp;
import java.time.Instant;

import org.springframework.beans.factory.annotation.Qualifier;
import org.springframework.boot.autoconfigure.condition.ConditionalOnProperty;
import org.springframework.jdbc.core.simple.JdbcClient;
import org.springframework.stereotype.Component;

import tz.healthcare.modules.identity.application.port.SmsSender;

/**
 * Development and test sender: writes the message to a table instead of sending it, so a developer reads the code with a
 * query. It exists only when {@code afya.auth.otp.sandbox-sms.enabled=true}, which the production profile never sets.
 */
@Component
@ConditionalOnProperty(prefix = "afya.auth.otp.sandbox-sms", name = "enabled", havingValue = "true")
class SandboxSmsSender implements SmsSender {

	private final JdbcClient jdbc;

	SandboxSmsSender(@Qualifier("identityJdbc") JdbcClient jdbc) {
		this.jdbc = jdbc;
	}

	@Override
	public void send(String phone, String message) {
		String mask = phone.length() > 6 ? phone.substring(1, 4) + "******" + phone.substring(phone.length() - 3) : "***";
		jdbc.sql("INSERT INTO identity.sandbox_sms (phone_mask, body, created_at) VALUES (:m, :b, :t)").param("m", mask)
				.param("b", message).param("t", Timestamp.from(Instant.now())).update();
	}
}
