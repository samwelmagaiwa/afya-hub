package tz.healthcare.modules.patient.presentation.rest;

import java.time.LocalDate;
import java.util.List;
import java.util.UUID;

import org.springframework.http.HttpStatus;
import org.springframework.security.access.prepost.PreAuthorize;
import org.springframework.web.bind.annotation.DeleteMapping;
import org.springframework.web.bind.annotation.GetMapping;
import org.springframework.web.bind.annotation.PathVariable;
import org.springframework.web.bind.annotation.PostMapping;
import org.springframework.web.bind.annotation.RequestBody;
import org.springframework.web.bind.annotation.RequestHeader;
import org.springframework.web.bind.annotation.RequestMapping;
import org.springframework.web.bind.annotation.ResponseStatus;
import org.springframework.web.bind.annotation.RestController;

import jakarta.validation.Valid;
import jakarta.validation.constraints.NotBlank;
import jakarta.validation.constraints.NotNull;
import jakarta.validation.constraints.Past;
import jakarta.validation.constraints.Pattern;
import jakarta.validation.constraints.Size;
import tz.healthcare.modules.patient.application.dto.PatientDtos.AddDependantCommand;
import tz.healthcare.modules.patient.application.dto.PatientDtos.DependantIdentityView;
import tz.healthcare.modules.patient.application.dto.PatientDtos.DependantView;
import tz.healthcare.modules.patient.application.service.DependantService;

/** The caller's own dependants. A dependant is only found through the caller's patient record. */
@RestController
@RequestMapping("/api/v1/patients/me/dependants")
@PreAuthorize("isAuthenticated()")
class DependantController {

	private final DependantService dependants;

	DependantController(DependantService dependants) {
		this.dependants = dependants;
	}

	record AddDependantRequest(@NotBlank @Size(min = 2, max = 120) String legalName, @NotNull @Past LocalDate dateOfBirth,
			@NotBlank @Pattern(regexp = "^(CHILD|WARD)$") String relationship) {
	}

	@PostMapping
	@ResponseStatus(HttpStatus.CREATED)
	DependantView add(@Valid @RequestBody AddDependantRequest r,
			@RequestHeader(name = "Idempotency-Key", required = false) @Size(max = 64) String idempotencyKey) {
		return dependants.add(new AddDependantCommand(r.legalName(), r.dateOfBirth(), r.relationship()), idempotencyKey);
	}

	@GetMapping
	List<DependantView> list() {
		return dependants.list();
	}

	@GetMapping("/{dependantId}/identity")
	DependantIdentityView identity(@PathVariable UUID dependantId) {
		return dependants.identity(dependantId);
	}

	@DeleteMapping("/{dependantId}")
	DependantView remove(@PathVariable UUID dependantId) {
		return dependants.remove(dependantId);
	}
}
