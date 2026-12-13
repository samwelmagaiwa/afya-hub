package tz.healthcare.modules.emergency.application.dto;

import java.util.List;

/**
 * Static emergency signposting (HCP-PRD-001 section 24, HCP-CLIN-002 section 9). {@code reviewStatus} tells the
 * client whether clinical governance has approved the wording; {@code emergencyNumber} is null unless an official
 * number has been configured, because none is stated in the specification.
 */
public record EmergencyGuidanceView(String language, String reviewStatus, String title, String message,
		List<String> steps, String emergencyNumber, String disclaimer) {
}
