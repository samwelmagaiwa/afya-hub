package tz.healthcare.modules.emergency.presentation.rest;

import org.springframework.security.access.prepost.PreAuthorize;
import org.springframework.web.bind.annotation.GetMapping;
import org.springframework.web.bind.annotation.RequestMapping;
import org.springframework.web.bind.annotation.RequestParam;
import org.springframework.web.bind.annotation.RestController;

import jakarta.validation.constraints.Pattern;
import tz.healthcare.modules.emergency.application.dto.EmergencyGuidanceView;
import tz.healthcare.modules.emergency.application.service.EmergencyGuidanceService;

/**
 * The one public endpoint. It needs no sign-in because a person in an emergency must not be stopped by a login
 * screen; it returns the same fixed text to everyone and reads no personal data.
 */
@RestController
@RequestMapping("/api/v1/public/emergency-guidance")
@PreAuthorize("permitAll()")
class EmergencyGuidanceController {

	private final EmergencyGuidanceService guidance;

	EmergencyGuidanceController(EmergencyGuidanceService guidance) {
		this.guidance = guidance;
	}

	@GetMapping
	EmergencyGuidanceView get(@RequestParam(defaultValue = "sw") @Pattern(regexp = "^(sw|en)$") String lang) {
		return guidance.guidance(lang);
	}
}
