package tz.healthcare.modules.patient.presentation.rest;

import java.time.LocalDate;

import org.springframework.http.HttpStatus;
import org.springframework.security.access.prepost.PreAuthorize;
import org.springframework.web.bind.annotation.GetMapping;
import org.springframework.web.bind.annotation.PostMapping;
import org.springframework.web.bind.annotation.RequestBody;
import org.springframework.web.bind.annotation.RequestMapping;
import org.springframework.web.bind.annotation.ResponseStatus;
import org.springframework.web.bind.annotation.RestController;

import jakarta.validation.Valid;
import jakarta.validation.constraints.NotBlank;
import jakarta.validation.constraints.NotNull;
import jakarta.validation.constraints.Past;
import jakarta.validation.constraints.Pattern;
import jakarta.validation.constraints.Size;
import tz.healthcare.modules.patient.application.dto.PatientDtos.PatientIdentityView;
import tz.healthcare.modules.patient.application.dto.PatientDtos.PatientProfileView;
import tz.healthcare.modules.patient.application.dto.PatientDtos.RegisterPatientCommand;
import tz.healthcare.modules.patient.application.service.PatientRegistryService;

/**
 * A signed-in person's own patient record. Every route is "me": no patient id appears in any path, query or body,
 * so there is no identifier to tamper with.
 */
@RestController
@RequestMapping("/api/v1/patients/me")
@PreAuthorize("isAuthenticated()")
class PatientController {

	private final PatientRegistryService patients;

	PatientController(PatientRegistryService patients) {
		this.patients = patients;
	}

	/** Only these fields are accepted; any other field in the body is rejected. */
	record RegisterPatientRequest(
			@NotBlank @Size(min = 2, max = 120) String legalName,
			@NotNull @Past LocalDate dateOfBirth,
			@NotBlank @Size(max = 24) String phone,
			@NotBlank @Pattern(regexp = "^(sw|en)$") String preferredLanguage,
			@NotBlank @Size(max = 32) String privacyNoticeVersion) {
	}

	@PostMapping
	@ResponseStatus(HttpStatus.CREATED)
	PatientProfileView register(@Valid @RequestBody RegisterPatientRequest request) {
		return patients.register(new RegisterPatientCommand(request.legalName(), request.dateOfBirth(),
				request.phone(), request.preferredLanguage(), request.privacyNoticeVersion()));
	}

	@GetMapping
	PatientProfileView me() {
		return patients.me();
	}

	@GetMapping("/identity")
	PatientIdentityView identity() {
		return patients.myIdentity();
	}
}
