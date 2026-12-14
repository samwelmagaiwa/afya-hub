package tz.healthcare.modules.appointment.presentation.rest;

import java.time.OffsetDateTime;
import java.util.List;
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
import tz.healthcare.modules.appointment.application.dto.AppointmentDtos.FacilityAppointmentView;
import tz.healthcare.modules.appointment.application.service.AppointmentService;

/**
 * A facility's appointments for the people who staff it. The facility in the path is only a name for the lookup: the
 * service checks that the signed-in user is an active member who may check people in, and answers "not found" otherwise.
 */
@RestController
@RequestMapping("/api/v1/facilities/{facilityId}/appointments")
@PreAuthorize("isAuthenticated()")
class FacilityAppointmentController {

	private final AppointmentService appointments;

	FacilityAppointmentController(AppointmentService appointments) {
		this.appointments = appointments;
	}

	@GetMapping
	List<FacilityAppointmentView> list(@PathVariable UUID facilityId,
			@RequestParam(required = false) @Pattern(regexp = "^[A-Z_]{1,20}$") String status,
			@RequestParam(required = false) @DateTimeFormat(iso = DateTimeFormat.ISO.DATE_TIME) OffsetDateTime from,
			@RequestParam(required = false) @DateTimeFormat(iso = DateTimeFormat.ISO.DATE_TIME) OffsetDateTime to,
			@RequestParam(required = false) @Min(1) @Max(100) Integer size) {
		return appointments.forFacility(facilityId, status, from == null ? null : from.toInstant(),
				to == null ? null : to.toInstant(), size);
	}
}
