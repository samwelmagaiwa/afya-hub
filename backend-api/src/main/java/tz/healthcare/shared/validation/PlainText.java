package tz.healthcare.shared.validation;

import tz.healthcare.shared.error.DomainExceptions.RuleViolation;

/**
 * Free text is stored and shown on other people's screens. It may not carry markup or control characters, so a
 * client that renders it carelessly still cannot be made to run injected content. This is defence in depth for stored
 * XSS: clients must also render the text as text, never as HTML.
 */
public final class PlainText {

	private PlainText() {
	}

	/** Returns the text unchanged, or throws a rule violation if it contains {@code <}, {@code >} or a control character. */
	public static String check(String text) {
		for (int i = 0; i < text.length(); i++) {
			char c = text.charAt(i);
			if (c == '<' || c == '>' || Character.isISOControl(c)) {
				throw new RuleViolation("A value contains characters that are not allowed.");
			}
		}
		return text;
	}

	/**
	 * For clinical text, which needs line breaks and signs such as "BP &lt;90". Control characters other than line
	 * breaks and tabs are refused, and so is anything shaped like an HTML tag or comment ({@code <} followed by a
	 * letter, {@code /}, {@code !} or {@code ?}). The text is stored as written; clients must still render it as text.
	 */
	public static String checkClinical(String text) {
		for (int i = 0; i < text.length(); i++) {
			char c = text.charAt(i);
			if (Character.isISOControl(c) && c != '\n' && c != '\r' && c != '\t') {
				throw new RuleViolation("A value contains characters that are not allowed.");
			}
			if (c == '<' && i + 1 < text.length()) {
				char next = text.charAt(i + 1);
				if (Character.isLetter(next) || next == '/' || next == '!' || next == '?') {
					throw new RuleViolation("A value contains characters that are not allowed.");
				}
			}
		}
		return text;
	}
}
