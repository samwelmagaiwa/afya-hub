package tz.healthcare.modules.patient.domain.enums;

/**
 * What a patient can consent to. HCP-CLIN-002 asks for purpose-specific consent but does not list the purposes;
 * these two are a working assumption until the data protection officer approves the list.
 */
public enum ConsentPurpose {
	NOTIFICATIONS, SERVICE_IMPROVEMENT
}
