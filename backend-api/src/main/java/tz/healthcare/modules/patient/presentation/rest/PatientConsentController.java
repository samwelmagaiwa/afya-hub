package tz.healthcare.modules.patient.presentation.rest;

import java.util.List;

import org.springframework.security.access.prepost.PreAuthorize;
import org.springframework.web.bind.annotation.GetMapping;
import org.springframework.web.bind.annotation.PostMapping;
import org.springframework.web.bind.annotation.RequestBody;
import org.springframework.web.bind.annotation.RequestMapping;
import org.springframework.web.bind.annotation.RestController;

import jakarta.validation.Valid;
import jakarta.validation.constraints.NotBlank;
import jakarta.validation.constraints.NotNull;
import jakarta.validation.constraints.Pattern;
import jakarta.validation.constraints.Size;
import tz.healthcare.modules.patient.application.dto.PatientDtos.ConsentCommand;
import tz.healthcare.modules.patient.application.dto.PatientDtos.ConsentView;
import tz.healthcare.modules.patient.application.service.ConsentService;

/** The caller's own consents. There is no patient id in any request. */
@RestController
@RequestMapping("/api/v1/patients/me/consents")
@PreAuthorize("isAuthenticated()")
class PatientConsentController {

	private final ConsentService consents;

	PatientConsentController(ConsentService consents) {
		this.consents = consents;
	}

	record ConsentRequest(@NotBlank @Pattern(regexp = "^[A-Z_]{1,24}$") String purpose, @NotNull Boolean granted,
			@Size(max = 32) String noticeVersion) {
	}

	@GetMapping
	List<ConsentView> list() {
		return consents.list();
	}

	@PostMapping
	List<ConsentView> set(@Valid @RequestBody ConsentRequest r) {
		return consents.set(new ConsentCommand(r.purpose(), r.granted(), r.noticeVersion()));
	}
}
