package tz.healthcare.modules.emergency;

import static org.assertj.core.api.Assertions.assertThat;
import static org.assertj.core.api.Assertions.assertThatThrownBy;

import org.junit.jupiter.api.Test;
import org.springframework.mock.env.MockEnvironment;

import tz.healthcare.modules.emergency.application.dto.EmergencyGuidanceView;
import tz.healthcare.modules.emergency.application.service.EmergencyGuidanceService;
import tz.healthcare.modules.emergency.application.service.EmergencyGuidanceService.Properties;
import tz.healthcare.shared.error.DomainExceptions.RuleViolation;

/** Emergency guidance: no invented number, flagged until approved, refuses to run unapproved in prod. */
class EmergencyGuidanceTest {

	private static EmergencyGuidanceService service(boolean approved, String number, String... profiles) {
		MockEnvironment env = new MockEnvironment();
		env.setActiveProfiles(profiles);
		return new EmergencyGuidanceService(new Properties(approved, number), env);
	}

	@Test
	void noNumberIsShipped_andUnapprovedContentIsFlagged() {
		EmergencyGuidanceView view = service(false, null).guidance("sw");
		assertThat(view.emergencyNumber()).isNull();
		assertThat(view.reviewStatus()).isEqualTo("PENDING_CLINICAL_APPROVAL");
		assertThat(view.language()).isEqualTo("sw");
		assertThat(view.steps()).isNotEmpty();
		assertThat(view.disclaimer()).isNotBlank();
	}

	@Test
	void englishIsAvailable_andAnUnknownLanguageIsRefused() {
		assertThat(service(false, null).guidance("en").language()).isEqualTo("en");
		assertThatThrownBy(() -> service(false, null).guidance("fr")).isInstanceOf(RuleViolation.class);
	}

	@Test
	void approvedContentAndConfiguredNumber_areReported() {
		EmergencyGuidanceView view = service(true, "+255700000000").guidance("en");
		assertThat(view.reviewStatus()).isEqualTo("APPROVED");
		assertThat(view.emergencyNumber()).isEqualTo("+255700000000");
	}

	@Test
	void aMalformedNumber_stopsStartup() {
		assertThatThrownBy(() -> service(true, "call me; DROP"))
				.isInstanceOf(IllegalStateException.class);
	}

	@Test
	void production_refusesToStartWithoutApproval() {
		assertThatThrownBy(() -> service(false, null, "prod")).isInstanceOf(IllegalStateException.class);
		assertThat(service(true, null, "prod")).isNotNull();
		assertThat(service(false, null, "dev")).as("other profiles may run unapproved").isNotNull();
	}
}
