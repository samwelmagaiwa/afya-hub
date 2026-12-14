package tz.healthcare.modules.appointment.presentation.rest;

import java.math.BigDecimal;
import java.time.OffsetDateTime;
import java.util.List;
import java.util.UUID;

import org.springframework.format.annotation.DateTimeFormat;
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
import jakarta.validation.constraints.Max;
import jakarta.validation.constraints.Min;
import jakarta.validation.constraints.NotNull;
import jakarta.validation.constraints.Pattern;
import jakarta.validation.constraints.Size;
import tz.healthcare.modules.appointment.application.dto.AppointmentDtos.AppointmentView;
import tz.healthcare.modules.appointment.application.dto.AppointmentDtos.BookCommand;
import tz.healthcare.modules.appointment.application.dto.AppointmentDtos.RescheduleCommand;
import tz.healthcare.modules.appointment.application.service.AppointmentService;
import tz.healthcare.shared.validation.WholeAmount;

/**
 * Booking and the life of an appointment. No patient, professional or facility id is accepted from the client: who is
 * booking, and who the appointment is assigned to, come from the slot and the signed-in user. Who may see or change an
 * appointment is decided by the service for each call (object-level authorisation).
 */
@RestController
@RequestMapping("/api/v1/appointments")
@PreAuthorize("isAuthenticated()")
class AppointmentController {

	private final AppointmentService appointments;

	AppointmentController(AppointmentService appointments) {
		this.appointments = appointments;
	}

	record BookRequest(@NotNull UUID slotId, UUID dependantId,
			@Pattern(regexp = "^[A-Z_]{1,20}$") String acknowledgedEquipment,
			@Size(max = 400) String visitAddress, @DecimalMin("0") @DecimalMax("10000000") BigDecimal acknowledgedTotalAmount) {
	}

	record RescheduleRequest(@NotNull UUID slotId, @Pattern(regexp = "^[A-Z_]{1,20}$") String acknowledgedEquipment) {
	}

	record DecisionRequest(@NotNull @Pattern(regexp = "^(ACCEPT|DECLINE)$") String decision) {
	}

	record OutcomeRequest(@NotNull @Pattern(regexp = "^(COMPLETED|NO_SHOW)$") String outcome) {
	}

	@PostMapping
	@ResponseStatus(HttpStatus.CREATED)
	AppointmentView book(@Valid @RequestBody BookRequest r,
			@RequestHeader(name = "Idempotency-Key", required = false) @Size(max = 64) String idempotencyKey) {
		return appointments.book(new BookCommand(r.slotId(), r.dependantId(), r.acknowledgedEquipment(), r.visitAddress(),
				WholeAmount.of(r.acknowledgedTotalAmount(), "total")),
				idempotencyKey);
	}

	@GetMapping
	List<AppointmentView> mine(@RequestParam(required = false) @Pattern(regexp = "^[A-Z_]{1,20}$") String status,
			@RequestParam(required = false) @DateTimeFormat(iso = DateTimeFormat.ISO.DATE_TIME) OffsetDateTime from,
			@RequestParam(required = false) @DateTimeFormat(iso = DateTimeFormat.ISO.DATE_TIME) OffsetDateTime to,
			@RequestParam(required = false) @Min(1) @Max(100) Integer size) {
		return appointments.mine(status, from == null ? null : from.toInstant(), to == null ? null : to.toInstant(),
				size);
	}

	@GetMapping("/{id}")
	AppointmentView get(@PathVariable UUID id) {
		return appointments.get(id);
	}

	@PostMapping("/{id}/cancel")
	AppointmentView cancel(@PathVariable UUID id) {
		return appointments.cancel(id);
	}

	@PostMapping("/{id}/reschedule")
	@ResponseStatus(HttpStatus.CREATED)
	AppointmentView reschedule(@PathVariable UUID id, @Valid @RequestBody RescheduleRequest r,
			@RequestHeader(name = "Idempotency-Key", required = false) @Size(max = 64) String idempotencyKey) {
		return appointments.reschedule(id, new RescheduleCommand(r.slotId(), r.acknowledgedEquipment()), idempotencyKey);
	}

	@PostMapping("/{id}/reschedule-request")
	AppointmentView requestReschedule(@PathVariable UUID id) {
		return appointments.requestReschedule(id);
	}

	@PostMapping("/{id}/check-in")
	AppointmentView checkIn(@PathVariable UUID id) {
		return appointments.checkIn(id);
	}

	@PostMapping("/{id}/arrival")
	AppointmentView arrival(@PathVariable UUID id) {
		return appointments.recordArrival(id);
	}

	@PostMapping("/{id}/decision")
	AppointmentView decide(@PathVariable UUID id, @Valid @RequestBody DecisionRequest r) {
		return appointments.decide(id, r.decision());
	}

	@PostMapping("/{id}/outcome")
	AppointmentView outcome(@PathVariable UUID id, @Valid @RequestBody OutcomeRequest r) {
		return appointments.recordOutcome(id, r.outcome());
	}
}
