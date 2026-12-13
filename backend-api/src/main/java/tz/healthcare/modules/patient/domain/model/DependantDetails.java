package tz.healthcare.modules.patient.domain.model;

import java.time.LocalDate;
import java.util.regex.Pattern;

import tz.healthcare.shared.error.DomainExceptions.RuleViolation;

/**
 * What a guardian declares about a dependant, validated as a last line of defence. Only children and wards under 18
 * are supported: an adult dependant needs that person's own consent and proof of authority, which cannot be
 * checked until evidence storage exists.
 */
public record DependantDetails(String legalName, LocalDate dateOfBirth, String relationship) {

	public static final int ADULT_AGE = 18;
	private static final Pattern NAME = Pattern.compile("^[\\p{L}][\\p{L} .'-]{1,119}$");

	public DependantDetails {
		legalName = legalName == null ? null : legalName.strip();
		if (legalName == null || !NAME.matcher(legalName).matches()) {
			throw new RuleViolation("The name is not valid.");
		}
		LocalDate today = LocalDate.now();
		if (dateOfBirth == null || dateOfBirth.isAfter(today)) {
			throw new RuleViolation("The date of birth is not valid.");
		}
		if (!dateOfBirth.plusYears(ADULT_AGE).isAfter(today)) {
			throw new RuleViolation("Only a person under 18 can be added as a dependant.");
		}
		if (!"CHILD".equals(relationship) && !"WARD".equals(relationship)) {
			throw new RuleViolation("The relationship must be CHILD or WARD.");
		}
	}

	/** The declaration lasts at most a year and never past the 18th birthday. */
	public LocalDate validUntil(LocalDate today) {
		LocalDate adult = dateOfBirth.plusYears(ADULT_AGE).minusDays(1);
		LocalDate year = today.plusYears(1);
		return adult.isBefore(year) ? adult : year;
	}
}
