package tz.healthcare.modules.encounter.presentation.rest;

import java.time.OffsetDateTime;
import java.util.List;
import java.util.UUID;

import org.springframework.format.annotation.DateTimeFormat;
import org.springframework.http.HttpStatus;
import org.springframework.http.ResponseEntity;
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
import tz.healthcare.modules.encounter.application.dto.EncounterDtos.AddRecordCommand;
import tz.healthcare.modules.encounter.application.dto.EncounterDtos.EncounterView;
import tz.healthcare.modules.encounter.application.dto.EncounterDtos.RecordList;
import tz.healthcare.modules.encounter.application.dto.EncounterDtos.RecordView;
import tz.healthcare.modules.encounter.application.service.EncounterService;

/**
 * Encounters and clinical records. Who the caller is comes from the token and the care relationship from the
 * database; no patient, professional or facility id is accepted in any body or parameter.
 */
@RestController
@RequestMapping("/api/v1")
@PreAuthorize("isAuthenticated()")
class EncounterController {

	record RecordRequest(@NotNull @Pattern(regexp = "^[A-Z_]{1,16}$") String type,
			@NotBlank @Size(max = 8000) String body, UUID amendsRecordId) {
	}

	private final EncounterService encounters;

	EncounterController(EncounterService encounters) {
		this.encounters = encounters;
	}

	@PostMapping("/appointments/{appointmentId}/encounter")
	ResponseEntity<EncounterView> start(@PathVariable UUID appointmentId) {
		var started = encounters.start(appointmentId);
		return ResponseEntity.status(started.created() ? HttpStatus.CREATED : HttpStatus.OK).body(started.encounter());
	}

	@GetMapping("/encounters/{id}")
	EncounterView get(@PathVariable UUID id) {
		return encounters.get(id);
	}

	@PostMapping("/encounters/{id}/records")
	@ResponseStatus(HttpStatus.CREATED)
	RecordView addRecord(@PathVariable UUID id, @Valid @RequestBody RecordRequest r,
			@RequestHeader(name = "Idempotency-Key", required = false) @Size(max = 64) String idempotencyKey) {
		return encounters.addRecord(id, new AddRecordCommand(r.type(), r.body(), r.amendsRecordId()), idempotencyKey);
	}

	@GetMapping("/encounters/{id}/records")
	RecordList records(@PathVariable UUID id) {
		return encounters.records(id);
	}

	@PostMapping("/encounters/{id}/completion")
	EncounterView complete(@PathVariable UUID id) {
		return encounters.complete(id);
	}

	@GetMapping("/professionals/me/encounters")
	List<EncounterView> mineAsProfessional(
			@RequestParam(required = false) @Pattern(regexp = "^[A-Z_]{1,16}$") String status,
			@RequestParam(required = false) @DateTimeFormat(iso = DateTimeFormat.ISO.DATE_TIME) OffsetDateTime from,
			@RequestParam(required = false) @DateTimeFormat(iso = DateTimeFormat.ISO.DATE_TIME) OffsetDateTime to,
			@RequestParam(required = false) @Min(1) @Max(100) Integer size) {
		return encounters.mineAsProfessional(status, from == null ? null : from.toInstant(),
				to == null ? null : to.toInstant(), size);
	}

	@GetMapping("/patients/me/encounters")
	List<EncounterView> mineAsPatient(
			@RequestParam(required = false) @Pattern(regexp = "^[A-Z_]{1,16}$") String status,
			@RequestParam(required = false) @DateTimeFormat(iso = DateTimeFormat.ISO.DATE_TIME) OffsetDateTime from,
			@RequestParam(required = false) @DateTimeFormat(iso = DateTimeFormat.ISO.DATE_TIME) OffsetDateTime to,
			@RequestParam(required = false) @Min(1) @Max(100) Integer size) {
		return encounters.mineAsPatient(status, from == null ? null : from.toInstant(),
				to == null ? null : to.toInstant(), size);
	}
}
