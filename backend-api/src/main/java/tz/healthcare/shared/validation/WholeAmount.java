package tz.healthcare.shared.validation;

import java.math.BigDecimal;

import tz.healthcare.shared.error.DomainExceptions.RuleViolation;

/**
 * Money arrives as a decimal number so that a fraction can be seen and refused: reading it straight into a whole number
 * would cut 1000.75 down to 1000 without a word. Only whole shillings are accepted (docs/security/PHASE5A_THREAT_MODEL.md D1).
 */
public final class WholeAmount {

	private WholeAmount() {
	}

	/** Null stays null; a value with a fractional part, or too large for a whole number, is refused. */
	public static Long of(BigDecimal value, String what) {
		if (value == null) {
			return null;
		}
		try {
			return value.longValueExact();
		}
		catch (ArithmeticException fractionOrTooLarge) {
			throw new RuleViolation("The " + what + " must be a whole number of shillings.");
		}
	}
}
