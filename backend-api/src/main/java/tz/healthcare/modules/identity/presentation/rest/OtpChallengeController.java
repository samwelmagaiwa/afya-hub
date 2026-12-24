package tz.healthcare.modules.identity.presentation.rest;

import org.springframework.http.HttpStatus;
import org.springframework.http.ResponseEntity;
import org.springframework.security.access.prepost.PreAuthorize;
import org.springframework.web.bind.annotation.PostMapping;
import org.springframework.web.bind.annotation.RequestBody;
import org.springframework.web.bind.annotation.RequestMapping;
import org.springframework.web.bind.annotation.RestController;

import jakarta.servlet.http.HttpServletRequest;
import jakarta.validation.Valid;
import jakarta.validation.constraints.NotNull;
import jakarta.validation.constraints.Pattern;
import tz.healthcare.modules.identity.application.dto.OtpDtos.ChallengeView;
import tz.healthcare.modules.identity.application.dto.OtpDtos.RequestResult;
import tz.healthcare.modules.identity.application.service.OtpLoginService;
import tz.healthcare.shared.error.DomainExceptions.TooManyRequests;

/**
 * Asks for a sign-in code. It needs no token (the caller has no account yet), so it answers every well-formed number alike
 * and is limited by number, device and source address. Threat model: docs/security/OTP_LOGIN_THREAT_MODEL.md O3, O4.
 */
@RestController
@PreAuthorize("permitAll()")
@RequestMapping("/api/v1/auth/otp")
class OtpChallengeController {

	private final OtpLoginService otp;

	OtpChallengeController(OtpLoginService otp) {
		this.otp = otp;
	}

	record ChallengeRequest(@NotNull @Pattern(regexp = "^[0-9+ \\-]{9,20}$") String phoneNumber,
			@NotNull @Pattern(regexp = "^[A-Za-z0-9_-]{16,64}$") String deviceId) {
	}

	@PostMapping("/challenges")
	ResponseEntity<ChallengeView> request(@Valid @RequestBody ChallengeRequest body, HttpServletRequest http) {
		RequestResult result = otp.request(body.phoneNumber(), body.deviceId(), http.getRemoteAddr());
		if (result.limited()) {
			throw new TooManyRequests(result.retryAfterSeconds());
		}
		return ResponseEntity.status(HttpStatus.CREATED).body(result.challenge());
	}
}
