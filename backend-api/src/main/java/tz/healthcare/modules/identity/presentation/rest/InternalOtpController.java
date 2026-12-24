package tz.healthcare.modules.identity.presentation.rest;

import java.util.Map;
import java.util.UUID;

import org.springframework.http.HttpStatus;
import org.springframework.http.ResponseEntity;
import org.springframework.security.access.prepost.PreAuthorize;
import org.springframework.web.bind.annotation.PostMapping;
import org.springframework.web.bind.annotation.RequestBody;
import org.springframework.web.bind.annotation.RequestHeader;
import org.springframework.web.bind.annotation.RequestMapping;
import org.springframework.web.bind.annotation.RestController;

import jakarta.validation.Valid;
import jakarta.validation.constraints.NotNull;
import jakarta.validation.constraints.Pattern;
import tz.healthcare.modules.identity.application.dto.OtpDtos.VerifyResult;
import tz.healthcare.modules.identity.application.service.OtpLoginService;
import tz.healthcare.shared.error.DomainExceptions.NotFound;

/**
 * Keycloak's way to check a sign-in code. It is authenticated by a shared key, not by a token, and must not be published by
 * the gateway. With no key configured the route does not exist. Threat model: O6.
 */
@RestController
@PreAuthorize("permitAll()")
@RequestMapping("/api/v1/internal/auth/otp")
class InternalOtpController {

	static final String KEY_HEADER = "X-Afya-Internal-Key";

	private final OtpLoginService otp;

	InternalOtpController(OtpLoginService otp) {
		this.otp = otp;
	}

	record VerifyRequest(@NotNull UUID challengeId, @NotNull @Pattern(regexp = "^[0-9]{6}$") String code) {
	}

	@PostMapping("/verify")
	ResponseEntity<Map<String, String>> verify(@RequestHeader(name = KEY_HEADER, required = false) String key,
			@Valid @RequestBody VerifyRequest body) {
		VerifyResult result = otp.verifyForKeycloak(key, body.challengeId(), body.code());
		return switch (result.status()) {
			case NOT_ENABLED -> throw new NotFound("Not found");
			case KEY_REFUSED, FAILED -> ResponseEntity.status(HttpStatus.UNAUTHORIZED).build();
			case OK -> ResponseEntity.ok(Map.of("phoneNumber", result.phoneNumber()));
		};
	}
}
