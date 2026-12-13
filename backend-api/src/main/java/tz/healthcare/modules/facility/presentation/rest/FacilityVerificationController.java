package tz.healthcare.modules.facility.presentation.rest;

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
import tz.healthcare.modules.facility.application.dto.FacilityDtos.FacilityDecisionCommand;
import tz.healthcare.modules.facility.application.dto.FacilityDtos.FacilityQueueItem;
import tz.healthcare.modules.facility.application.service.FacilityRegistryService;

/** The verification officer's facility queue and decisions. Verification officers only. */
@RestController
@RequestMapping("/api/v1/admin/facility-verifications")
@PreAuthorize("hasRole('VERIFICATION_OFFICER')")
class FacilityVerificationController {

	private final FacilityRegistryService facilities;

	FacilityVerificationController(FacilityRegistryService facilities) {
		this.facilities = facilities;
	}

	record DecisionRequest(@NotBlank @Pattern(regexp = "^(APPROVE|REJECT)$") String decision,
			@Size(max = 300) String reason, @Size(max = 200) String sourceReference) {
	}

	record SuspendRequest(@NotBlank @Size(min = 10, max = 300) String reason) {
	}

	@GetMapping
	List<FacilityQueueItem> queue(@RequestParam(required = false) @Pattern(regexp = "^[A-Z_]{1,16}$") String status,
			@RequestParam(defaultValue = "0") @Min(0) @Max(10000) int page,
			@RequestParam(defaultValue = "25") @Min(1) @Max(50) int size) {
		return facilities.queue(status, page, size);
	}

	@PostMapping("/{id}/decision")
	Map<String, String> decide(@PathVariable UUID id, @Valid @RequestBody DecisionRequest r) {
		return Map.of("status", facilities.decide(id, new FacilityDecisionCommand(r.decision(), r.reason(),
				r.sourceReference())));
	}

	@PostMapping("/{id}/suspension")
	Map<String, String> suspend(@PathVariable UUID id, @Valid @RequestBody SuspendRequest r) {
		return Map.of("status", facilities.suspend(id, r.reason()));
	}
}
