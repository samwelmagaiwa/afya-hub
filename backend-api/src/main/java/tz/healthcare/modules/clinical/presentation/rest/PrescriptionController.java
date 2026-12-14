package tz.healthcare.modules.clinical.presentation.rest;

import java.util.List;
import java.util.UUID;

import org.springframework.http.HttpStatus;
import org.springframework.security.access.prepost.PreAuthorize;
import org.springframework.web.bind.annotation.GetMapping;
import org.springframework.web.bind.annotation.PathVariable;
import org.springframework.web.bind.annotation.PostMapping;
import org.springframework.web.bind.annotation.RequestBody;
import org.springframework.web.bind.annotation.RequestHeader;
import org.springframework.web.bind.annotation.RequestMapping;
import org.springframework.web.bind.annotation.RequestParam;
import org.springframework.web.bind.annotation.ResponseStatus;
import org.springframework.web.bind.annotation.RestController;

import jakarta.validation.Valid;
import jakarta.validation.constraints.Max;
import jakarta.validation.constraints.Min;
import jakarta.validation.constraints.NotBlank;
import jakarta.validation.constraints.NotNull;
import jakarta.validation.constraints.Pattern;
import jakarta.validation.constraints.Size;
import tz.healthcare.modules.clinical.application.dto.PrescriptionDtos.IssueCommand;
import tz.healthcare.modules.clinical.application.dto.PrescriptionDtos.Item;
import tz.healthcare.modules.clinical.application.dto.PrescriptionDtos.PrescriptionList;
import tz.healthcare.modules.clinical.application.dto.PrescriptionDtos.PrescriptionView;
import tz.healthcare.modules.clinical.application.service.PrescriptionService;

/**
 * Prescriptions. The caller comes from the token and the care relationship from the database; no patient, professional,
 * facility, author or time is accepted in any body or parameter.
 */
@RestController
@RequestMapping("/api/v1")
@PreAuthorize("isAuthenticated()")
class PrescriptionController {

	record ItemRequest(@NotBlank @Size(max = 120) String medicine, @Size(max = 40) String strength, @Size(max = 40) String form,
			@NotNull @Pattern(regexp = "^[A-Z_]{1,16}$") String route, @NotBlank @Size(max = 80) String dose,
			@NotBlank @Size(max = 80) String frequency, @Min(1) @Max(90) int durationDays, @Min(1) @Max(1000) int quantity,
			@NotBlank @Size(max = 20) String quantityUnit, @Size(max = 300) String instructions) {
		Item toItem() {
			return new Item(medicine, strength, form, route, dose, frequency, durationDays, quantity, quantityUnit, instructions);
		}
	}

	record IssueRequest(@NotNull @Size(min = 1, max = 10) List<@NotNull @Valid ItemRequest> items,
			@Min(1) @Max(90) Integer validForDays, UUID replacesPrescriptionId, boolean confirmsNoControlledMedicine) {
	}

	record CancelRequest(@NotNull @Pattern(regexp = "^[A-Z_]{1,20}$") String reason) {
	}

	private final PrescriptionService prescriptions;

	PrescriptionController(PrescriptionService prescriptions) {
		this.prescriptions = prescriptions;
	}

	@PostMapping("/encounters/{encounterId}/prescriptions")
	@ResponseStatus(HttpStatus.CREATED)
	PrescriptionView issue(@PathVariable UUID encounterId, @Valid @RequestBody IssueRequest r,
			@RequestHeader(name = "Idempotency-Key", required = false) @Size(max = 64) String idempotencyKey) {
		return prescriptions.issue(encounterId, new IssueCommand(r.items().stream().map(ItemRequest::toItem).toList(),
				r.validForDays(), r.replacesPrescriptionId(), r.confirmsNoControlledMedicine()), idempotencyKey);
	}

	@GetMapping("/encounters/{encounterId}/prescriptions")
	PrescriptionList forEncounter(@PathVariable UUID encounterId) {
		return prescriptions.forEncounter(encounterId);
	}

	@GetMapping("/prescriptions/{id}")
	PrescriptionView get(@PathVariable UUID id) {
		return prescriptions.get(id);
	}

	@PostMapping("/prescriptions/{id}/cancellation")
	PrescriptionView cancel(@PathVariable UUID id, @Valid @RequestBody CancelRequest r) {
		return prescriptions.cancel(id, r.reason());
	}

	@GetMapping("/patients/me/prescriptions")
	List<PrescriptionView> mine(@RequestParam(required = false) @Pattern(regexp = "^[A-Z_]{1,16}$") String status,
			@RequestParam(required = false) @Min(1) @Max(100) Integer size) {
		return prescriptions.mine(status, size);
	}
}
