package tz.healthcare.modules.pharmacy.presentation.rest;

import java.time.LocalDate;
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
import tz.healthcare.modules.pharmacy.application.dto.PharmacyDtos.DispenseCommand;
import tz.healthcare.modules.pharmacy.application.dto.PharmacyDtos.PharmacyList;
import tz.healthcare.modules.pharmacy.application.dto.PharmacyDtos.DispensedLine;
import tz.healthcare.modules.pharmacy.application.dto.PharmacyDtos.PharmacyShareView;
import tz.healthcare.modules.pharmacy.application.dto.PharmacyDtos.Queue;
import tz.healthcare.modules.pharmacy.application.dto.PharmacyDtos.ShareList;
import tz.healthcare.modules.pharmacy.application.dto.PharmacyDtos.ShareView;
import tz.healthcare.modules.pharmacy.application.service.PharmacyService;

/**
 * Sharing a prescription and dispensing it. The caller comes from the token; no patient, pharmacist, medicine name,
 * status or time of dispensing is accepted in any body or parameter.
 */
@RestController
@RequestMapping("/api/v1")
@PreAuthorize("isAuthenticated()")
class PharmacyController {

	record ShareRequest(@NotNull UUID prescriptionId, @NotNull UUID facilityId) {
	}

	record LineRequest(@Min(1) @Max(10) int line, @Min(1) @Max(1000) int quantity,
			@NotBlank @Size(max = 40) String batchNumber, @NotNull LocalDate expiryDate) {
		DispensedLine toLine() {
			return new DispensedLine(line, quantity, batchNumber, expiryDate);
		}
	}

	record DispenseRequest(@NotNull @Size(min = 1, max = 10) List<@NotNull @Valid LineRequest> lines, boolean counselled,
			boolean confirmsPrescriptionReviewed) {
	}

	record RejectRequest(@NotNull @Pattern(regexp = "^[A-Z_]{1,32}$") String reason) {
	}

	private final PharmacyService pharmacy;

	PharmacyController(PharmacyService pharmacy) {
		this.pharmacy = pharmacy;
	}

	@PostMapping("/pharmacy-shares")
	@ResponseStatus(HttpStatus.CREATED)
	ShareView share(@Valid @RequestBody ShareRequest r) {
		return pharmacy.share(r.prescriptionId(), r.facilityId());
	}

	@GetMapping("/patients/me/pharmacy-shares")
	ShareList mine(@RequestParam(required = false) @Min(1) @Max(100) Integer size) {
		return pharmacy.mine(size);
	}

	@PostMapping("/pharmacy-shares/{id}/revocation")
	ShareView revoke(@PathVariable UUID id) {
		return pharmacy.revoke(id);
	}

	@GetMapping("/pharmacies/mine")
	PharmacyList myPharmacies() {
		return pharmacy.myPharmacies();
	}

	@GetMapping("/pharmacies/{facilityId}/prescription-shares")
	Queue queue(@PathVariable UUID facilityId, @RequestParam(required = false) @Min(1) @Max(100) Integer size) {
		return pharmacy.queue(facilityId, size);
	}

	@GetMapping("/pharmacy-shares/{id}")
	PharmacyShareView open(@PathVariable UUID id) {
		return pharmacy.open(id);
	}

	@PostMapping("/pharmacy-shares/{id}/dispensings")
	@ResponseStatus(HttpStatus.CREATED)
	PharmacyShareView dispense(@PathVariable UUID id, @Valid @RequestBody DispenseRequest r,
			@RequestHeader(name = "Idempotency-Key", required = false) @Size(max = 64) String idempotencyKey) {
		return pharmacy.dispense(id, new DispenseCommand(r.lines().stream().map(LineRequest::toLine).toList(), r.counselled(),
				r.confirmsPrescriptionReviewed()), idempotencyKey);
	}

	@PostMapping("/pharmacy-shares/{id}/rejection")
	PharmacyShareView reject(@PathVariable UUID id, @Valid @RequestBody RejectRequest r) {
		return pharmacy.reject(id, r.reason());
	}
}
