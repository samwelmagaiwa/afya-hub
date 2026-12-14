package tz.healthcare.modules.appointment.presentation.rest;

import java.time.OffsetDateTime;
import java.util.UUID;

import org.springframework.format.annotation.DateTimeFormat;
import org.springframework.security.access.prepost.PreAuthorize;
import org.springframework.web.bind.annotation.GetMapping;
import org.springframework.web.bind.annotation.PathVariable;
import org.springframework.web.bind.annotation.RequestMapping;
import org.springframework.web.bind.annotation.RequestParam;
import org.springframework.web.bind.annotation.RestController;

import jakarta.validation.constraints.Max;
import jakarta.validation.constraints.Min;
import jakarta.validation.constraints.Pattern;
import tz.healthcare.modules.appointment.application.dto.AppointmentDtos.SlotPage;
import tz.healthcare.modules.appointment.application.service.AvailabilityService;

/**
 * The open slots of a provider found through discovery. It sits under the discovery path so it shares the strict read
 * limit that guards against scraping.
 */
@RestController
@RequestMapping("/api/v1/discovery/providers")
@PreAuthorize("isAuthenticated()")
class SlotSearchController {

	private final AvailabilityService availability;

	SlotSearchController(AvailabilityService availability) {
		this.availability = availability;
	}

	@GetMapping("/{providerId}/slots")
	SlotPage slots(@PathVariable UUID providerId, @RequestParam(required = false) UUID facilityId,
			@RequestParam(required = false) @Pattern(regexp = "^[A-Z_]{1,16}$") String mode,
			@RequestParam(required = false) @DateTimeFormat(iso = DateTimeFormat.ISO.DATE_TIME) OffsetDateTime from,
			@RequestParam(required = false) @DateTimeFormat(iso = DateTimeFormat.ISO.DATE_TIME) OffsetDateTime to,
			@RequestParam(required = false) @Min(1) @Max(100) Integer size) {
		return availability.openSlots(providerId, facilityId, mode, from == null ? null : from.toInstant(),
				to == null ? null : to.toInstant(), size);
	}
}
