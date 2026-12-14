package tz.healthcare.modules.discovery.presentation.rest;

import org.springframework.security.access.prepost.PreAuthorize;
import org.springframework.web.bind.annotation.GetMapping;
import org.springframework.web.bind.annotation.RequestMapping;
import org.springframework.web.bind.annotation.RequestParam;
import org.springframework.web.bind.annotation.RestController;

import jakarta.validation.constraints.DecimalMax;
import jakarta.validation.constraints.DecimalMin;
import jakarta.validation.constraints.Max;
import jakarta.validation.constraints.Min;
import jakarta.validation.constraints.NotNull;
import jakarta.validation.constraints.Pattern;
import jakarta.validation.constraints.Size;
import tz.healthcare.modules.discovery.application.dto.DiscoveryDtos.FacilityResult;
import tz.healthcare.modules.discovery.application.dto.DiscoveryDtos.ProviderResult;
import tz.healthcare.modules.discovery.application.dto.DiscoveryDtos.SearchQuery;
import tz.healthcare.modules.discovery.application.dto.DiscoveryDtos.SearchResult;
import tz.healthcare.modules.discovery.application.service.DiscoveryService;

/**
 * Finding verified facilities and professionals near a place. Signed-in callers only; a strict per-user read limit
 * applies (see {@code afya.rate-limit.strict-read-paths}). The location comes in the query string for the length of
 * one request and is never stored or logged.
 */
@RestController
@RequestMapping("/api/v1/discovery")
@PreAuthorize("isAuthenticated()")
class DiscoveryController {

	private final DiscoveryService discovery;

	DiscoveryController(DiscoveryService discovery) {
		this.discovery = discovery;
	}

	@GetMapping("/facilities")
	SearchResult<FacilityResult> facilities(@RequestParam @NotNull @DecimalMin("-90") @DecimalMax("90") Double lat,
			@RequestParam @NotNull @DecimalMin("-180") @DecimalMax("180") Double lon,
			@RequestParam(name = "radius_km", required = false) @Min(1) @Max(500) Integer radiusKm,
			@RequestParam(required = false) @Pattern(regexp = "^[A-Z_]{1,16}$") String service,
			@RequestParam(required = false) @Pattern(regexp = "^[A-Z_]{1,16}$") String mode,
			@RequestParam(required = false) @Pattern(regexp = "^[A-Z_]{1,24}$") String type,
			@RequestParam(required = false) @Size(max = 60) String q,
			@RequestParam(name = "open_now", required = false) Boolean openNow,
			@RequestParam(defaultValue = "20") @Min(1) @Max(50) int size) {
		return discovery.facilities(new SearchQuery(lat, lon, radiusKm, service, mode, type, q, openNow, null, size));
	}

	@GetMapping("/providers")
	SearchResult<ProviderResult> providers(@RequestParam @NotNull @DecimalMin("-90") @DecimalMax("90") Double lat,
			@RequestParam @NotNull @DecimalMin("-180") @DecimalMax("180") Double lon,
			@RequestParam(name = "radius_km", required = false) @Min(1) @Max(500) Integer radiusKm,
			@RequestParam(required = false) @Pattern(regexp = "^[A-Z_]{1,16}$") String service,
			@RequestParam(required = false) @Pattern(regexp = "^[A-Z_]{1,16}$") String mode,
			@RequestParam(required = false) @Pattern(regexp = "^[A-Z_]{1,32}$") String profession,
			@RequestParam(name = "open_now", required = false) Boolean openNow,
			@RequestParam(defaultValue = "20") @Min(1) @Max(50) int size) {
		return discovery.providers(new SearchQuery(lat, lon, radiusKm, service, mode, null, null, openNow, profession, size));
	}
}
