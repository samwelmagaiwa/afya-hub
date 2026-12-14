package tz.healthcare.modules.appointment.presentation.rest;

import java.math.BigDecimal;
import java.time.OffsetDateTime;
import java.util.List;
import java.util.UUID;

import org.springframework.format.annotation.DateTimeFormat;
import org.springframework.http.HttpStatus;
import org.springframework.security.access.prepost.PreAuthorize;
import org.springframework.web.bind.annotation.DeleteMapping;
import org.springframework.web.bind.annotation.GetMapping;
import org.springframework.web.bind.annotation.PathVariable;
import org.springframework.web.bind.annotation.PostMapping;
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
import jakarta.validation.constraints.NotNull;
import jakarta.validation.constraints.Pattern;
import tz.healthcare.modules.appointment.application.dto.AppointmentDtos.AppointmentView;
import tz.healthcare.modules.appointment.application.dto.AppointmentDtos.ProviderSlotView;
import tz.healthcare.modules.appointment.application.dto.AppointmentDtos.PublishCommand;
import tz.healthcare.modules.appointment.application.service.AppointmentService;
import tz.healthcare.modules.appointment.application.service.AvailabilityService;
import tz.healthcare.shared.validation.WholeAmount;

/**
 * A professional's own calendar and the appointments assigned to them. There is no professional id in any path or
 * body: whose calendar this is comes from the signed-in user, so one professional cannot reach another's.
 */
@RestController
@RequestMapping("/api/v1/professionals/me")
@PreAuthorize("isAuthenticated()")
class ProviderCalendarController {

	private final AvailabilityService availability;
	private final AppointmentService appointments;

	ProviderCalendarController(AvailabilityService availability, AppointmentService appointments) {
		this.availability = availability;
		this.appointments = appointments;
	}

	record PublishRequest(@NotNull UUID facilityId, @NotNull @Pattern(regexp = "^[A-Z_]{1,16}$") String family,
			@NotNull @Pattern(regexp = "^[A-Z_]{1,16}$") String mode,
			@Pattern(regexp = "^[A-Z_]{1,20}$") String equipmentModel, @NotNull OffsetDateTime startsAt,
			@NotNull OffsetDateTime endsAt, @NotNull @Min(10) @Max(120) Integer slotMinutes,
			@DecimalMin("0") @DecimalMax("10000000") BigDecimal serviceAmount,
			@DecimalMin("0") @DecimalMax("10000000") BigDecimal travelAmount,
			@DecimalMin("0") @DecimalMax("10000000") BigDecimal consumablesAmount) {
	}

	@PostMapping("/availability")
	@ResponseStatus(HttpStatus.CREATED)
	List<ProviderSlotView> publish(@Valid @RequestBody PublishRequest r) {
		return availability.publish(new PublishCommand(r.facilityId(), r.family(), r.mode(), r.equipmentModel(),
				r.startsAt().toInstant(), r.endsAt().toInstant(), r.slotMinutes(), WholeAmount.of(r.serviceAmount(), "service amount"),
				WholeAmount.of(r.travelAmount(), "travel amount"), WholeAmount.of(r.consumablesAmount(), "consumables amount")));
	}

	@GetMapping("/availability")
	List<ProviderSlotView> slots(@RequestParam(required = false) @DateTimeFormat(iso = DateTimeFormat.ISO.DATE_TIME) OffsetDateTime from,
			@RequestParam(required = false) @DateTimeFormat(iso = DateTimeFormat.ISO.DATE_TIME) OffsetDateTime to,
			@RequestParam(required = false) @Min(1) @Max(100) Integer size) {
		return availability.mine(from == null ? null : from.toInstant(), to == null ? null : to.toInstant(), size);
	}

	@DeleteMapping("/availability/{slotId}")
	@ResponseStatus(HttpStatus.NO_CONTENT)
	void withdraw(@PathVariable UUID slotId) {
		availability.withdraw(slotId);
	}

	@GetMapping("/appointments")
	List<AppointmentView> assigned(@RequestParam(required = false) @Pattern(regexp = "^[A-Z_]{1,20}$") String status,
			@RequestParam(required = false) @DateTimeFormat(iso = DateTimeFormat.ISO.DATE_TIME) OffsetDateTime from,
			@RequestParam(required = false) @DateTimeFormat(iso = DateTimeFormat.ISO.DATE_TIME) OffsetDateTime to,
			@RequestParam(required = false) @Min(1) @Max(100) Integer size) {
		return appointments.assignedToMe(status, from == null ? null : from.toInstant(),
				to == null ? null : to.toInstant(), size);
	}
}
