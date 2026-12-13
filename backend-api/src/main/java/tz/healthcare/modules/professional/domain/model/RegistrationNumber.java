package tz.healthcare.modules.professional.domain.model;

import java.util.Locale;
import java.util.regex.Pattern;

import tz.healthcare.shared.error.DomainExceptions.RuleViolation;

/** A regulator-issued registration number, normalised (trimmed, upper case) so equal numbers compare equal. */
public record RegistrationNumber(String value) {

	private static final Pattern FORMAT = Pattern.compile("^[A-Z0-9][A-Z0-9/._-]{2,29}$");

	public RegistrationNumber {
		value = value == null ? null : value.strip().toUpperCase(Locale.ROOT);
		if (value == null || !FORMAT.matcher(value).matches()) {
			throw new RuleViolation("The registration number is not valid.");
		}
	}

	/** Last three characters for display to the applicant, for example {@code ***123}. */
	public String masked() {
		return "***" + value.substring(value.length() - 3);
	}
}
