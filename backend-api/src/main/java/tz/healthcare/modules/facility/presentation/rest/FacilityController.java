package tz.healthcare.modules.facility.presentation.rest;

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
import jakarta.validation.constraints.DecimalMax;
import jakarta.validation.constraints.DecimalMin;
import jakarta.validation.constraints.NotBlank;
import jakarta.validation.constraints.NotNull;
import jakarta.validation.constraints.Pattern;
import jakarta.validation.constraints.Size;
import tz.healthcare.modules.facility.application.dto.FacilityDtos.AffiliationDecisionCommand;
import tz.healthcare.modules.facility.application.dto.FacilityDtos.AffiliationRequestCommand;
import tz.healthcare.modules.facility.application.dto.FacilityDtos.AffiliationView;
import tz.healthcare.modules.facility.application.dto.FacilityDtos.FacilityView;
import tz.healthcare.modules.facility.application.dto.FacilityDtos.LicenceInput;
import tz.healthcare.modules.facility.application.dto.FacilityDtos.RegisterFacilityCommand;
import tz.healthcare.modules.facility.application.service.FacilityRegistryService;

/**
 * Facilities and affiliations. There is no tenant or facility id in any request body: which facility a caller may
 * act for is decided from their membership. A facility id in a path only names the facility being asked about, and
 * the caller's membership is checked against it.
 */
@RestController
@RequestMapping("/api/v1/facilities")
@PreAuthorize("isAuthenticated()")
class FacilityController {

	private final FacilityRegistryService facilities;

	FacilityController(FacilityRegistryService facilities) {
		this.facilities = facilities;
	}

	record LicenceRequest(@NotBlank @Size(max = 60) String authority, @NotBlank @Size(max = 60) String licenceType,
			@NotBlank @Size(max = 60) String licenceNumber, @NotNull LocalDate validTo) {
	}

	record RegisterFacilityRequest(@NotBlank @Size(min = 2, max = 160) String legalName,
			@Size(max = 160) String tradingName, @NotBlank @Size(max = 24) String facilityType,
			@NotBlank @Size(max = 16) String jurisdiction, @Size(max = 32) String hfrIdentifier,
			@NotBlank @Size(min = 5, max = 240) String addressText,
			@NotNull @DecimalMin("-90") @DecimalMax("90") Double latitude,
			@NotNull @DecimalMin("-180") @DecimalMax("180") Double longitude, @NotNull @Valid LicenceRequest licence) {
	}

	record AffiliationRequest(@NotBlank @Size(min = 2, max = 60) String roleAtFacility,
			@Size(max = 60) String department, @NotNull LocalDate startDate,
			@NotBlank @Pattern(regexp = "^(EMPLOYEE|CONTRACTOR|VISITING|LOCUM)$") String workArrangement,
			@NotNull Boolean current, LocalDate endDate) {
	}

	record AffiliationDecisionRequest(@NotBlank @Pattern(regexp = "^(APPROVE|REJECT)$") String decision) {
	}

	@PostMapping
	@ResponseStatus(HttpStatus.CREATED)
	FacilityView register(@Valid @RequestBody RegisterFacilityRequest r,
			@RequestHeader(name = "Idempotency-Key", required = false) @Size(max = 64) String idempotencyKey) {
		return facilities.register(new RegisterFacilityCommand(r.legalName(), r.tradingName(), r.facilityType(),
				r.jurisdiction(), r.hfrIdentifier(), r.addressText(), r.latitude(), r.longitude(),
				new LicenceInput(r.licence().authority(), r.licence().licenceType(), r.licence().licenceNumber(),
						r.licence().validTo())),
				idempotencyKey);
	}

	@GetMapping("/mine")
	List<FacilityView> mine() {
		return facilities.mine();
	}

	@GetMapping("/{facilityId}")
	FacilityView get(@PathVariable UUID facilityId) {
		return facilities.get(facilityId);
	}

	@PostMapping("/{facilityId}/affiliations")
	@ResponseStatus(HttpStatus.CREATED)
	AffiliationView requestAffiliation(@PathVariable UUID facilityId, @Valid @RequestBody AffiliationRequest r) {
		return facilities.requestAffiliation(facilityId, new AffiliationRequestCommand(r.roleAtFacility(), r.department(),
				r.startDate(), r.workArrangement(), r.current(), r.endDate()));
	}

	@GetMapping("/{facilityId}/affiliations")
	List<AffiliationView> affiliations(@PathVariable UUID facilityId,
			@RequestParam(required = false) @Pattern(regexp = "^[A-Z_]{1,16}$") String status) {
		return facilities.affiliations(facilityId, status);
	}

	@PostMapping("/{facilityId}/affiliations/{affiliationId}/decision")
	AffiliationView decideAffiliation(@PathVariable UUID facilityId, @PathVariable UUID affiliationId,
			@Valid @RequestBody AffiliationDecisionRequest r) {
		return facilities.decideAffiliation(facilityId, affiliationId, new AffiliationDecisionCommand(r.decision()));
	}
}
