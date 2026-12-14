package tz.healthcare.modules.facility.presentation.rest;

import java.time.LocalDate;
import java.time.LocalTime;
import java.util.List;
import java.util.UUID;

import org.springframework.http.HttpStatus;
import org.springframework.security.access.prepost.PreAuthorize;
import org.springframework.web.bind.annotation.GetMapping;
import org.springframework.web.bind.annotation.PatchMapping;
import org.springframework.web.bind.annotation.PathVariable;
import org.springframework.web.bind.annotation.PostMapping;
import org.springframework.web.bind.annotation.PutMapping;
import org.springframework.web.bind.annotation.RequestBody;
import org.springframework.web.bind.annotation.RequestMapping;
import org.springframework.web.bind.annotation.RequestParam;
import org.springframework.web.bind.annotation.ResponseStatus;
import org.springframework.web.bind.annotation.RestController;

import jakarta.validation.Valid;
import jakarta.validation.constraints.DecimalMax;
import jakarta.validation.constraints.DecimalMin;
import jakarta.validation.constraints.Max;
import jakarta.validation.constraints.Min;
import jakarta.validation.constraints.NotBlank;
import jakarta.validation.constraints.NotNull;
import jakarta.validation.constraints.Pattern;
import jakarta.validation.constraints.Size;
import tz.healthcare.modules.facility.application.dto.FacilityDtos.BranchCommand;
import tz.healthcare.modules.facility.application.dto.FacilityDtos.BranchView;
import tz.healthcare.modules.facility.application.dto.FacilityDtos.ChangeView;
import tz.healthcare.modules.facility.application.dto.FacilityDtos.FacilitySummary;
import tz.healthcare.modules.facility.application.dto.FacilityDtos.FacilityView;
import tz.healthcare.modules.facility.application.dto.FacilityDtos.HoursInput;
import tz.healthcare.modules.facility.application.dto.FacilityDtos.LicenceInput;
import tz.healthcare.modules.facility.application.dto.FacilityDtos.LicenceView;
import tz.healthcare.modules.facility.application.dto.FacilityDtos.ProfileUpdateCommand;
import tz.healthcare.modules.facility.application.dto.FacilityDtos.ServiceOffer;
import tz.healthcare.modules.facility.application.service.FacilityProfileService;

/**
 * What a facility owns after registration, and the search for verified facilities. The caller's membership decides
 * what they may change; there is no tenant id in any body.
 */
@RestController
@RequestMapping("/api/v1/facilities")
@PreAuthorize("isAuthenticated()")
class FacilityProfileController {

	private final FacilityProfileService profiles;

	FacilityProfileController(FacilityProfileService profiles) {
		this.profiles = profiles;
	}

	record HoursRequest(@Min(1) @Max(7) int weekday, @NotNull LocalTime opens, @NotNull LocalTime closes) {
	}

	record ProfileRequest(@Size(max = 160) String tradingName, @Size(min = 5, max = 240) String addressText,
			@DecimalMin("-90") @DecimalMax("90") Double latitude, @DecimalMin("-180") @DecimalMax("180") Double longitude,
			@Size(max = 7) List<@Valid HoursRequest> operatingHours) {
	}

	record NewLicenceRequest(@NotBlank @Size(max = 60) String authority, @NotBlank @Size(max = 60) String licenceType,
			@NotBlank @Size(max = 60) String licenceNumber, @NotNull LocalDate validTo) {
	}

	record BranchRequest(@NotBlank @Size(min = 2, max = 120) String name,
			@NotBlank @Size(min = 5, max = 240) String addressText,
			@NotNull @DecimalMin("-90") @DecimalMax("90") Double latitude,
			@NotNull @DecimalMin("-180") @DecimalMax("180") Double longitude) {
	}

	@GetMapping("/search")
	List<FacilitySummary> search(@RequestParam @Size(min = 3, max = 60) String q,
			@RequestParam(required = false) @Pattern(regexp = "^[A-Z_]{1,24}$") String type,
			@RequestParam(required = false) @Pattern(regexp = "^TZ-[A-Z]{1,16}$") String jurisdiction,
			@RequestParam(defaultValue = "10") @Min(1) @Max(20) int size) {
		return profiles.search(q, type, jurisdiction, size);
	}

	@PostMapping("/{facilityId}/licences")
	@ResponseStatus(HttpStatus.CREATED)
	LicenceView addLicence(@PathVariable UUID facilityId, @Valid @RequestBody NewLicenceRequest r) {
		return profiles.addLicence(facilityId,
				new LicenceInput(r.authority(), r.licenceType(), r.licenceNumber(), r.validTo()));
	}

	@PatchMapping("/{facilityId}/profile")
	FacilityView updateProfile(@PathVariable UUID facilityId, @Valid @RequestBody ProfileRequest r) {
		List<HoursInput> hours = r.operatingHours() == null ? null
				: r.operatingHours().stream().map(h -> new HoursInput(h.weekday(), h.opens(), h.closes())).toList();
		return profiles.updateProfile(facilityId,
				new ProfileUpdateCommand(r.tradingName(), r.addressText(), r.latitude(), r.longitude(), hours));
	}

	record ServicesRequest(@NotNull @Size(max = 6) List<@Valid ServiceRequest> services) {
	}

	record ServiceRequest(@NotBlank @Pattern(regexp = "^[A-Z_]{1,16}$") String family,
			@NotNull @Size(min = 1, max = 3) List<@NotBlank @Pattern(regexp = "^[A-Z_]{1,16}$") String> modes) {
	}

	/** Replaces what the facility says it offers. Facility owners and administrators only. */
	@PutMapping("/{facilityId}/services")
	List<ServiceOffer> replaceServices(@PathVariable UUID facilityId, @Valid @RequestBody ServicesRequest r) {
		return profiles.replaceServices(facilityId,
				r.services().stream().map(x -> new ServiceOffer(x.family(), x.modes())).toList());
	}

	@GetMapping("/{facilityId}/services")
	List<ServiceOffer> services(@PathVariable UUID facilityId) {
		return profiles.services(facilityId);
	}

	@GetMapping("/{facilityId}/changes")
	List<ChangeView> changes(@PathVariable UUID facilityId) {
		return profiles.changes(facilityId);
	}

	@PostMapping("/{facilityId}/branches")
	@ResponseStatus(HttpStatus.CREATED)
	BranchView addBranch(@PathVariable UUID facilityId, @Valid @RequestBody BranchRequest r) {
		return profiles.addBranch(facilityId, new BranchCommand(r.name(), r.addressText(), r.latitude(), r.longitude()));
	}

	@GetMapping("/{facilityId}/branches")
	List<BranchView> branches(@PathVariable UUID facilityId) {
		return profiles.branches(facilityId);
	}

	@PostMapping("/{facilityId}/branches/{branchId}/closure")
	BranchView closeBranch(@PathVariable UUID facilityId, @PathVariable UUID branchId) {
		return profiles.closeBranch(facilityId, branchId);
	}
}
