package tz.healthcare.modules.patient.domain;

import static org.assertj.core.api.Assertions.assertThat;
import static org.assertj.core.api.Assertions.assertThatThrownBy;

import java.time.LocalDate;
import java.util.HashSet;
import java.util.Set;

import org.junit.jupiter.api.Test;

import tz.healthcare.modules.patient.domain.model.PatientDetails;
import tz.healthcare.modules.patient.domain.model.PatientPublicId;
import tz.healthcare.shared.error.DomainExceptions.RuleViolation;

/** Server-side validation of patient input and the shape of the public patient id. */
class PatientDetailsTest {

	private static PatientDetails details(String name, LocalDate dob, String phone, String lang) {
		return new PatientDetails(name, dob, phone, lang);
	}

	@Test
	void generatedIds_haveTheDocumentedShape_noLookAlikes_andDoNotRepeat() {
		Set<String> seen = new HashSet<>();
		for (int i = 0; i < 2000; i++) {
			String id = PatientPublicId.generate();
			assertThat(id).matches("^PTZ-[0-9A-HJKMNP-TV-Z]{5}-[0-9A-HJKMNP-TV-Z]{5}$");
			seen.add(id);
		}
		assertThat(seen).hasSize(2000);
	}

	@Test
	void validDetails_areAccepted_andPhoneSpacesAreRemoved() {
		PatientDetails d = details("  Asha Mwakyusa ", LocalDate.of(1990, 5, 1), "+255 712 345-678", "sw");
		assertThat(d.legalName()).isEqualTo("Asha Mwakyusa");
		assertThat(d.phone()).isEqualTo("+255712345678");
	}

	@Test
	void badNames_areRefused() {
		for (String bad : new String[] { null, "", " ", "A", "<script>alert(1)</script>", "Robert'); DROP TABLE x;--",
				"12345", "A".repeat(121) }) {
			assertThatThrownBy(() -> details(bad, LocalDate.of(1990, 1, 1), "+255712345678", "sw"))
					.as("%s", bad).isInstanceOf(RuleViolation.class);
		}
	}

	@Test
	void badDatesOfBirth_areRefused() {
		for (LocalDate bad : new LocalDate[] { null, LocalDate.now(), LocalDate.now().plusDays(1),
				LocalDate.now().minusYears(131) }) {
			assertThatThrownBy(() -> details("Asha Mwakyusa", bad, "+255712345678", "sw")).as("%s", bad)
					.isInstanceOf(RuleViolation.class);
		}
	}

	@Test
	void badPhonesAndLanguages_areRefused() {
		for (String bad : new String[] { null, "", "0712345678", "+0712345678", "+25571", "+255 abc", "255712345678" }) {
			assertThatThrownBy(() -> details("Asha Mwakyusa", LocalDate.of(1990, 1, 1), bad, "sw")).as("%s", bad)
					.isInstanceOf(RuleViolation.class);
		}
		for (String bad : new String[] { null, "", "fr", "SW" }) {
			assertThatThrownBy(() -> details("Asha Mwakyusa", LocalDate.of(1990, 1, 1), "+255712345678", bad))
					.as("%s", bad).isInstanceOf(RuleViolation.class);
		}
	}
}
