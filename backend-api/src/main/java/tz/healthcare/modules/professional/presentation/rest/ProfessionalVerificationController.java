package tz.healthcare.modules.professional.presentation.rest;

import java.time.LocalDate;
import java.util.List;
import java.util.Map;
import java.util.UUID;

import org.springframework.security.access.prepost.PreAuthorize;
import org.springframework.web.bind.annotation.GetMapping;
import org.springframework.web.bind.annotation.PathVariable;
import org.springframework.web.bind.annotation.PostMapping;
import org.springframework.web.bind.annotation.RequestBody;
import org.springframework.web.bind.annotation.RequestMapping;
import org.springframework.web.bind.annotation.RequestParam;
import org.springframework.web.bind.annotation.RestController;

import jakarta.validation.Valid;
import jakarta.validation.constraints.Max;
import jakarta.validation.constraints.Min;
import jakarta.validation.constraints.NotBlank;
import jakarta.validation.constraints.Pattern;
import jakarta.validation.constraints.Size;
import tz.healthcare.modules.professional.application.dto.ProfessionalDtos.DecisionCommand;
import tz.healthcare.modules.professional.application.dto.ProfessionalDtos.ReviewDetail;
import tz.healthcare.modules.professional.application.dto.ProfessionalDtos.ReviewQueueItem;
import tz.healthcare.modules.professional.application.service.ProfessionalRegistryService;

/** The verification officer's queue and decisions. Verification officers only; the service also bars self-review. */
@RestController
@RequestMapping("/api/v1/admin/professional-verifications")
@PreAuthorize("hasAuthority('PROFESSIONAL_VERIFY')")
class ProfessionalVerificationController {

	private final ProfessionalRegistryService professionals;

	ProfessionalVerificationController(ProfessionalRegistryService professionals) {
		this.professionals = professionals;
	}

	record DecisionRequest(@NotBlank @Pattern(regexp = "^(APPROVE|REJECT|REQUEST_INFO)$") String decision,
			@Size(max = 300) String reason, @Size(max = 200) String sourceReference, LocalDate licenceValidTo,
			@Size(max = 300) String restrictions) {
	}

	record SuspendRequest(@NotBlank @Size(min = 10, max = 300) String reason) {
	}

	@GetMapping
	List<ReviewQueueItem> queue(
			@RequestParam(required = false) @Pattern(regexp = "^[A-Z_]{1,16}$") String status,
			@RequestParam(defaultValue = "0") @Min(0) @Max(10000) int page,
			@RequestParam(defaultValue = "25") @Min(1) @Max(50) int size) {
		return professionals.queue(status, page, size);
	}

	@GetMapping("/{id}")
	ReviewDetail detail(@PathVariable UUID id) {
		return professionals.detail(id);
	}

	@PostMapping("/{id}/decision")
	Map<String, String> decide(@PathVariable UUID id, @Valid @RequestBody DecisionRequest request) {
		String status = professionals.decide(id, new DecisionCommand(request.decision(), request.reason(),
				request.sourceReference(), request.licenceValidTo(), request.restrictions()));
		return Map.of("status", status);
	}

	@PostMapping("/{id}/suspension")
	Map<String, String> suspend(@PathVariable UUID id, @Valid @RequestBody SuspendRequest request) {
		return Map.of("status", professionals.suspend(id, request.reason()));
	}
}
