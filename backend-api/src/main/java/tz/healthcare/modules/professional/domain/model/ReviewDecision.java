package tz.healthcare.modules.professional.domain.model;

import java.time.LocalDate;

import tz.healthcare.modules.professional.domain.enums.DecisionKind;
import tz.healthcare.shared.error.DomainExceptions.RuleViolation;

/**
 * A verification officer's decision. Approval must name the source the officer checked (the council's permitted
 * manual route) and a licence end date in the future; rejection and information requests must give a reason, so
 * the applicant and the audit trail can see why (HCP-CLIN-002 sections 3 and 17).
 */
public record ReviewDecision(DecisionKind kind, String reason, String sourceReference, LocalDate licenceValidTo,
		String restrictions) {

	private static final int MAX_LICENCE_YEARS = 10;

	public ReviewDecision {
		if (kind == null) {
			throw new RuleViolation("A decision is required.");
		}
		reason = trim(reason);
		sourceReference = trim(sourceReference);
		restrictions = trim(restrictions);
		if (kind == DecisionKind.APPROVE) {
			if (sourceReference == null || sourceReference.length() < 5) {
				throw new RuleViolation("Approval needs the source that was checked.");
			}
			LocalDate today = LocalDate.now();
			if (licenceValidTo == null || !licenceValidTo.isAfter(today)
					|| licenceValidTo.isAfter(today.plusYears(MAX_LICENCE_YEARS))) {
				throw new RuleViolation("The licence end date must be in the future.");
			}
		}
		else if (reason == null || reason.length() < 10) {
			throw new RuleViolation("A reason of at least 10 characters is required.");
		}
	}

	private static String trim(String value) {
		return value == null || value.isBlank() ? null : value.strip();
	}
}
