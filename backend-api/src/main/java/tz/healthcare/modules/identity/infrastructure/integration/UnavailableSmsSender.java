package tz.healthcare.modules.identity.infrastructure.integration;

import org.springframework.boot.autoconfigure.condition.ConditionalOnProperty;
import org.springframework.stereotype.Component;

import tz.healthcare.modules.identity.application.port.SmsSender;
import tz.healthcare.shared.error.DomainExceptions.Unavailable;

/**
 * Stands in until a real SMS provider's adapter exists: every send is refused, so no code is created without a way to deliver
 * it, and the sandbox can never be on by accident.
 */
@Component
@ConditionalOnProperty(prefix = "afya.auth.otp.sandbox-sms", name = "enabled", havingValue = "false", matchIfMissing = true)
class UnavailableSmsSender implements SmsSender {

	@Override
	public void send(String phone, String message) {
		throw new Unavailable("Sign-in by phone is not available right now.");
	}
}
