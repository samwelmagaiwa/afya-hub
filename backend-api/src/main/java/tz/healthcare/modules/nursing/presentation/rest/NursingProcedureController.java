package tz.healthcare.modules.nursing.presentation.rest;

import java.util.UUID;

import org.springframework.http.HttpStatus;
import org.springframework.security.access.prepost.PreAuthorize;
import org.springframework.web.bind.annotation.GetMapping;
import org.springframework.web.bind.annotation.PathVariable;
import org.springframework.web.bind.annotation.PostMapping;
import org.springframework.web.bind.annotation.RequestBody;
import org.springframework.web.bind.annotation.RequestHeader;
import org.springframework.web.bind.annotation.RequestMapping;
import org.springframework.web.bind.annotation.ResponseStatus;
import org.springframework.web.bind.annotation.RestController;

import jakarta.validation.Valid;
import jakarta.validation.constraints.NotNull;
import jakarta.validation.constraints.Pattern;
import jakarta.validation.constraints.Size;
import tz.healthcare.modules.nursing.application.dto.NursingDtos.RecordCommand;
import tz.healthcare.modules.nursing.application.dto.NursingDtos.RecordList;
import tz.healthcare.modules.nursing.application.dto.NursingDtos.RecordView;
import tz.healthcare.modules.nursing.application.service.NursingProcedureService;

/**
 * Procedure records in a consultation. The caller comes from the token and the care relationship from the database;
 * no patient, professional or facility id is accepted anywhere.
 */
@RestController
@RequestMapping("/api/v1")
@PreAuthorize("isAuthenticated()")
class NursingProcedureController {

	record RecordRequest(@NotNull @Pattern(regexp = "^[A-Z][A-Z0-9_]{2,39}$") String procedureCode,
			@NotNull @Pattern(regexp = "^[A-Z_]{1,16}$") String outcome, boolean suitabilityChecked,
			boolean equipmentChecked, Boolean prescriptionVerified, Boolean patientItemsVerified, boolean wasteDisposed,
			boolean instructionsGiven, @Size(max = 4000) String note) {
	}

	private final NursingProcedureService procedures;

	NursingProcedureController(NursingProcedureService procedures) {
		this.procedures = procedures;
	}

	@PostMapping("/encounters/{encounterId}/nursing-procedures")
	@ResponseStatus(HttpStatus.CREATED)
	RecordView record(@PathVariable UUID encounterId, @Valid @RequestBody RecordRequest r,
			@RequestHeader(name = "Idempotency-Key", required = false) @Size(max = 64) String idempotencyKey) {
		return procedures.record(encounterId, new RecordCommand(r.procedureCode(), r.outcome(), r.suitabilityChecked(),
				r.equipmentChecked(), r.prescriptionVerified(), r.patientItemsVerified(), r.wasteDisposed(),
				r.instructionsGiven(), r.note()), idempotencyKey);
	}

	@GetMapping("/encounters/{encounterId}/nursing-procedures")
	RecordList records(@PathVariable UUID encounterId) {
		return procedures.records(encounterId);
	}
}
