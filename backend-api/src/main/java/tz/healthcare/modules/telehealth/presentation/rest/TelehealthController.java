package tz.healthcare.modules.telehealth.presentation.rest;

import java.util.UUID;

import org.springframework.http.HttpStatus;
import org.springframework.security.access.prepost.PreAuthorize;
import org.springframework.web.bind.annotation.GetMapping;
import org.springframework.web.bind.annotation.PathVariable;
import org.springframework.web.bind.annotation.PostMapping;
import org.springframework.web.bind.annotation.RequestBody;
import org.springframework.web.bind.annotation.RequestMapping;
import org.springframework.web.bind.annotation.ResponseStatus;
import org.springframework.web.bind.annotation.RestController;

import jakarta.validation.Valid;
import jakarta.validation.constraints.NotNull;
import jakarta.validation.constraints.Pattern;

import tz.healthcare.modules.telehealth.application.dto.TelehealthDtos.JoinView;
import tz.healthcare.modules.telehealth.application.dto.TelehealthDtos.SessionView;
import tz.healthcare.modules.telehealth.application.service.TelehealthService;

/** Video visits. Who may do what to which visit is decided in the service. */
@RestController
@RequestMapping("/api/v1/telehealth/sessions")
@PreAuthorize("isAuthenticated()")
class TelehealthController {

	record TelehealthSessionRequest(@NotNull UUID appointmentId) {
	}

	record WaitingRoomRequest(@NotNull Boolean limitationsAcknowledged, @NotNull Boolean inTanzania) {
	}

	record TelehealthEndRequest(
			@NotNull @Pattern(regexp = "^(COMPLETED|NEEDS_IN_PERSON|TECHNICAL_FAILURE|NOT_HELD)$") String outcome,
			@NotNull Boolean identityConfirmed) {
	}

	record ConnectionProblemRequest(@NotNull @Pattern(
			regexp = "^(NETWORK_LOST|RECONNECTED|CAMERA_UNAVAILABLE|MICROPHONE_UNAVAILABLE|PERMISSION_DENIED|JOIN_FAILED)$") String problem) {
	}

	private final TelehealthService telehealth;

	TelehealthController(TelehealthService telehealth) {
		this.telehealth = telehealth;
	}

	@PostMapping
	SessionView open(@Valid @RequestBody TelehealthSessionRequest request) {
		return telehealth.open(request.appointmentId());
	}

	@GetMapping("/{id}")
	SessionView get(@PathVariable UUID id) {
		return telehealth.get(id);
	}

	@PostMapping("/{id}/waiting-room")
	SessionView enterWaitingRoom(@PathVariable UUID id, @Valid @RequestBody WaitingRoomRequest request) {
		return telehealth.enterWaitingRoom(id, request.limitationsAcknowledged(), request.inTanzania());
	}

	@PostMapping("/{id}/admit")
	SessionView admit(@PathVariable UUID id) {
		return telehealth.admit(id);
	}

	@PostMapping("/{id}/remove")
	SessionView remove(@PathVariable UUID id) {
		return telehealth.remove(id);
	}

	@PostMapping("/{id}/join-token")
	JoinView joinToken(@PathVariable UUID id) {
		return telehealth.joinToken(id);
	}

	@PostMapping("/{id}/connection-problems")
	@ResponseStatus(HttpStatus.NO_CONTENT)
	void reportProblem(@PathVariable UUID id, @Valid @RequestBody ConnectionProblemRequest request) {
		telehealth.reportProblem(id, request.problem());
	}

	@PostMapping("/{id}/end")
	SessionView end(@PathVariable UUID id, @Valid @RequestBody TelehealthEndRequest request) {
		return telehealth.end(id, request.outcome(), request.identityConfirmed());
	}
}
