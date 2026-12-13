package tz.healthcare.modules.professional.presentation.rest;

import java.util.UUID;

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
import jakarta.validation.constraints.Size;
import tz.healthcare.modules.professional.application.dto.ProfessionalDtos.LookupCommand;
import tz.healthcare.modules.professional.application.dto.ProfessionalDtos.LookupView;
import tz.healthcare.modules.professional.application.dto.ProfessionalDtos.ProfessionalView;
import tz.healthcare.modules.professional.application.dto.ProfessionalDtos.ResubmitCommand;
import tz.healthcare.modules.professional.application.dto.ProfessionalDtos.SubmitCommand;
import tz.healthcare.modules.professional.application.service.ProfessionalRegistryService;

/**
 * The applicant's side of professional onboarding. Lookups happen on the server only; the client never talks to a
 * regulator. Requests accept only the listed fields: the authority, status, validity and every other registry fact
 * are decided by the server and the verification officer, so there is nothing to mass-assign.
 */
@RestController
@RequestMapping("/api/v1")
@PreAuthorize("isAuthenticated()")
class ProfessionalController {

	private final ProfessionalRegistryService professionals;

	ProfessionalController(ProfessionalRegistryService professionals) {
		this.professionals = professionals;
	}

	record LookupRequest(@NotBlank @Size(max = 32) String profession, @NotBlank @Size(max = 16) String jurisdiction,
			@NotBlank @Size(max = 40) String registrationNumber) {
	}

	record SubmitRequest(@NotNull UUID lookupId, @NotBlank @Size(min = 2, max = 120) String displayName,
			@Size(max = 500) String qualificationSummary) {
	}

	record ResubmitRequest(@Size(max = 500) String qualificationSummary) {
	}

	@PostMapping("/professional-registry/lookups")
	@ResponseStatus(HttpStatus.CREATED)
	LookupView lookup(@Valid @RequestBody LookupRequest request) {
		return professionals.lookup(new LookupCommand(request.profession(), request.jurisdiction(),
				request.registrationNumber()));
	}

	@PostMapping("/professionals/submissions")
	@ResponseStatus(HttpStatus.CREATED)
	ProfessionalView submit(@Valid @RequestBody SubmitRequest request) {
		return professionals.submit(new SubmitCommand(request.lookupId(), request.displayName(),
				request.qualificationSummary()));
	}

	@GetMapping("/professionals/me")
	ProfessionalView me() {
		return professionals.me();
	}

	@PostMapping("/professionals/me/resubmission")
	ProfessionalView resubmit(@Valid @RequestBody ResubmitRequest request) {
		return professionals.resubmit(new ResubmitCommand(request.qualificationSummary()));
	}
}
