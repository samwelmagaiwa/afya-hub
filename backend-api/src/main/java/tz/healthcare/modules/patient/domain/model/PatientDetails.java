package tz.healthcare.modules.patient.domain.model;

import java.time.LocalDate;
import java.util.regex.Pattern;

import tz.healthcare.shared.error.DomainExceptions.RuleViolation;

/**
 * The identity attributes a patient supplies, validated as a last line of defence behind the request validation
 * (HCP-ARCH-003 section 31.4: never trust client-side or controller-only checks). Collects only what is needed
 * for identification and care (HCP-UX-004 section 4.1).
 */
public record PatientDetails(String legalName, LocalDate dateOfBirth, String phone, String preferredLanguage) {

	private static final Pattern NAME = Pattern.compile("^[\\p{L}][\\p{L} .'-]{1,119}$");
	private static final Pattern PHONE = Pattern.compile("^\\+[1-9][0-9]{7,14}$");
	private static final int MAX_AGE_YEARS = 130;

	public PatientDetails {
		legalName = legalName == null ? null : legalName.strip();
		phone = phone == null ? null : phone.replaceAll("[\\s-]", "");
		if (legalName == null || !NAME.matcher(legalName).matches()) {
			throw new RuleViolation("The name is not valid.");
		}
		LocalDate today = LocalDate.now();
		if (dateOfBirth == null || !dateOfBirth.isBefore(today) || dateOfBirth.isBefore(today.minusYears(MAX_AGE_YEARS))) {
			throw new RuleViolation("The date of birth is not valid.");
		}
		if (phone == null || !PHONE.matcher(phone).matches()) {
			throw new RuleViolation("The phone number must be in international format, for example +255712345678.");
		}
		if (!"sw".equals(preferredLanguage) && !"en".equals(preferredLanguage)) {
			throw new RuleViolation("The language must be sw or en.");
		}
	}
}
