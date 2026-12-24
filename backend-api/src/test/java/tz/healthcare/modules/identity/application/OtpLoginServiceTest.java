package tz.healthcare.modules.identity.application;

import static org.assertj.core.api.Assertions.assertThat;
import static org.assertj.core.api.Assertions.assertThatThrownBy;

import org.junit.jupiter.api.Test;

import tz.healthcare.modules.identity.application.service.OtpLoginService;
import tz.healthcare.modules.identity.application.service.OtpProperties;
import tz.healthcare.shared.error.DomainExceptions.RuleViolation;

/** The number rules and the limit settings, with no database (docs/security/OTP_LOGIN_THREAT_MODEL.md O5, T5). */
class OtpLoginServiceTest {

	@Test
	void everyAcceptedFormOfAMobileGivesTheSameNumber() {
		for (String form : new String[] { "+255712345678", "255712345678", "0712345678", "712345678", "+255 712 345 678", "0712-345-678" }) {
			assertThat(OtpLoginService.normalise(form)).as(form).isEqualTo("+255712345678");
		}
		assertThat(OtpLoginService.normalise("0612345678")).isEqualTo("+255612345678");
	}

	@Test
	void anythingElseIsRefused() {
		for (String bad : new String[] { null, "", " ", "abc", "3344", "0512345678", "+254712345678", "+2557123456789", "+25571234567",
				"07123456789", "+255 7' OR 1=1", "0712345678\n0712345679", "٠٧١٢٣٤٥٦٧٨", "+255７１２３４５６７８" }) {
			assertThatThrownBy(() -> OtpLoginService.normalise(bad)).as(String.valueOf(bad)).isInstanceOf(RuleViolation.class);
		}
	}

	@Test
	void theDefaultsAreTheDocumentedLimits() {
		OtpProperties p = new OtpProperties(5, 60, 3, 10, 5, 20, 5000, 5, 10, "", new OtpProperties.SandboxSms(false));
		assertThat(p.internalRouteOn()).isFalse();
		assertThat(new OtpProperties(5, 60, 3, 10, 5, 20, 5000, 5, 10, "k".repeat(32), null).internalRouteOn()).isTrue();
	}

	@Test
	void aShortKeyOrASillyLimitStopsTheApplicationStarting() {
		assertThatThrownBy(() -> new OtpProperties(5, 60, 3, 10, 5, 20, 5000, 5, 10, "short", null)).isInstanceOf(IllegalStateException.class);
		assertThatThrownBy(() -> new OtpProperties(0, 60, 3, 10, 5, 20, 5000, 5, 10, "", null)).isInstanceOf(IllegalStateException.class);
		assertThatThrownBy(() -> new OtpProperties(60, 60, 3, 10, 5, 20, 5000, 5, 10, "", null)).isInstanceOf(IllegalStateException.class);
		assertThatThrownBy(() -> new OtpProperties(5, 60, 3, 2, 5, 20, 5000, 5, 10, "", null)).isInstanceOf(IllegalStateException.class);
		assertThatThrownBy(() -> new OtpProperties(5, 60, 3, 10, 5, 20, 5000, 5, 3, "", null)).isInstanceOf(IllegalStateException.class);
	}
}
