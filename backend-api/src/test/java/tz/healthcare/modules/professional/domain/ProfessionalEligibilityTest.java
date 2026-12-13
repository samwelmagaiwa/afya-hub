package tz.healthcare.modules.professional.domain;

import static org.assertj.core.api.Assertions.assertThat;
import static org.assertj.core.api.Assertions.assertThatThrownBy;

import java.time.Instant;
import java.time.LocalDate;
import java.util.UUID;

import org.junit.jupiter.api.Test;

import tz.healthcare.modules.professional.domain.enums.DecisionKind;
import tz.healthcare.modules.professional.domain.enums.Profession;
import tz.healthcare.modules.professional.domain.enums.ProfessionalStatus;
import tz.healthcare.modules.professional.domain.model.Eligibility;
import tz.healthcare.modules.professional.domain.model.ProfessionalProfile;
import tz.healthcare.modules.professional.domain.model.ProfessionalRegistration;
import tz.healthcare.modules.professional.domain.model.RegistrationNumber;
import tz.healthcare.modules.professional.domain.model.ReviewDecision;
import tz.healthcare.shared.error.DomainExceptions.RuleViolation;
import tz.healthcare.shared.model.Jurisdiction;

/** Booking eligibility fails closed and decisions need their evidence (T16). */
class ProfessionalEligibilityTest {

	private static final LocalDate TODAY = LocalDate.of(2026, 6, 1);

	private static ProfessionalProfile profile(ProfessionalStatus status) {
		return new ProfessionalProfile(UUID.randomUUID(), UUID.randomUUID(), Profession.NURSE, Jurisdiction.TZ_MAINLAND,
				"A Nurse", null, status, false, Instant.now(), null);
	}

	private static ProfessionalRegistration registration(boolean verified, String status, LocalDate validTo) {
		return new ProfessionalRegistration(UUID.randomUUID(), "TNMC", "enc", "bidx", status, validTo, null, null,
				null, verified);
	}

	@Test
	void verifiedAndInDate_isBookable() {
		assertThat(Eligibility.isBookable(profile(ProfessionalStatus.VERIFIED),
				registration(true, "ACTIVE", TODAY.plusDays(1)), TODAY)).isTrue();
		assertThat(Eligibility.isBookable(profile(ProfessionalStatus.VERIFIED),
				registration(true, "ACTIVE", TODAY), TODAY)).as("last valid day").isTrue();
	}

	@Test
	void anyOtherStatus_isNotBookable() {
		for (ProfessionalStatus status : ProfessionalStatus.values()) {
			if (status != ProfessionalStatus.VERIFIED) {
				assertThat(Eligibility.isBookable(profile(status), registration(true, "ACTIVE", TODAY.plusDays(30)), TODAY))
						.as(status.name()).isFalse();
			}
		}
	}

	@Test
	void lapsedLicence_isNotBookable_evenIfStillMarkedVerified() {
		assertThat(Eligibility.isBookable(profile(ProfessionalStatus.VERIFIED),
				registration(true, "ACTIVE", TODAY.minusDays(1)), TODAY)).isFalse();
	}

	@Test
	void unverifiedRegistrationOrMissingDate_isNotBookable() {
		assertThat(Eligibility.isBookable(profile(ProfessionalStatus.VERIFIED),
				registration(false, "ACTIVE", TODAY.plusDays(30)), TODAY)).isFalse();
		assertThat(Eligibility.isBookable(profile(ProfessionalStatus.VERIFIED),
				registration(true, "ACTIVE", null), TODAY)).isFalse();
		assertThat(Eligibility.isBookable(profile(ProfessionalStatus.VERIFIED),
				registration(true, "SUSPENDED", TODAY.plusDays(30)), TODAY)).isFalse();
	}

	@Test
	void approval_needsASourceAndAFutureLicenceDate() {
		LocalDate future = LocalDate.now().plusYears(1);
		assertThat(new ReviewDecision(DecisionKind.APPROVE, null, "Checked on the council register", future, null))
				.isNotNull();
		assertThatThrownBy(() -> new ReviewDecision(DecisionKind.APPROVE, null, null, future, null))
				.isInstanceOf(RuleViolation.class);
		assertThatThrownBy(() -> new ReviewDecision(DecisionKind.APPROVE, null, "Checked register", null, null))
				.isInstanceOf(RuleViolation.class);
		assertThatThrownBy(() -> new ReviewDecision(DecisionKind.APPROVE, null, "Checked register",
				LocalDate.now().minusDays(1), null)).isInstanceOf(RuleViolation.class);
		assertThatThrownBy(() -> new ReviewDecision(DecisionKind.APPROVE, null, "Checked register",
				LocalDate.now().plusYears(50), null)).isInstanceOf(RuleViolation.class);
	}

	@Test
	void rejectionAndInfoRequest_needAReason() {
		assertThatThrownBy(() -> new ReviewDecision(DecisionKind.REJECT, "no", null, null, null))
				.isInstanceOf(RuleViolation.class);
		assertThatThrownBy(() -> new ReviewDecision(DecisionKind.REQUEST_INFO, null, null, null, null))
				.isInstanceOf(RuleViolation.class);
		assertThat(new ReviewDecision(DecisionKind.REJECT, "Number not found on the register", null, null, null))
				.isNotNull();
	}

	@Test
	void registrationNumber_isNormalisedAndValidated() {
		assertThat(new RegistrationNumber("  mct/12345 ").value()).isEqualTo("MCT/12345");
		assertThat(new RegistrationNumber("MCT/12345").masked()).isEqualTo("***345");
		for (String bad : new String[] { null, "", "  ", "ab", "MCT 12345", "MCT';DROP TABLE x;--", "<script>",
				"A".repeat(31) }) {
			assertThatThrownBy(() -> new RegistrationNumber(bad)).as("%s", bad).isInstanceOf(RuleViolation.class);
		}
	}

	@Test
	void mainlandAuthoritiesAreMapped_zanzibarIsExplicitlyUnmapped() {
		assertThat(Profession.MEDICAL_PRACTITIONER.authorityFor(Jurisdiction.TZ_MAINLAND)).isEqualTo("MCT");
		assertThat(Profession.NURSE.authorityFor(Jurisdiction.TZ_MAINLAND)).isEqualTo("TNMC");
		assertThat(Profession.NURSE.authorityFor(Jurisdiction.TZ_ZANZIBAR)).isEqualTo("ZANZIBAR_UNMAPPED");
	}
}
