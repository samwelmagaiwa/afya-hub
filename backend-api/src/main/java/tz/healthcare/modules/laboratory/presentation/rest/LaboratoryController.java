package tz.healthcare.modules.laboratory.presentation.rest;

import java.util.List;
import java.util.UUID;

import org.springframework.http.HttpStatus;
import org.springframework.security.access.prepost.PreAuthorize;
import org.springframework.web.bind.annotation.GetMapping;
import org.springframework.web.bind.annotation.PathVariable;
import org.springframework.web.bind.annotation.PostMapping;
import org.springframework.web.bind.annotation.PutMapping;
import org.springframework.web.bind.annotation.RequestBody;
import org.springframework.web.bind.annotation.RequestMapping;
import org.springframework.web.bind.annotation.ResponseStatus;
import org.springframework.web.bind.annotation.RestController;

import jakarta.validation.Valid;
import jakarta.validation.constraints.Max;
import jakarta.validation.constraints.Min;
import jakarta.validation.constraints.NotBlank;
import jakarta.validation.constraints.NotEmpty;
import jakarta.validation.constraints.NotNull;
import jakarta.validation.constraints.Pattern;
import jakarta.validation.constraints.Size;

import tz.healthcare.modules.laboratory.application.dto.LaboratoryDtos.NewTest;
import tz.healthcare.modules.laboratory.application.dto.LaboratoryDtos.OfferingList;
import tz.healthcare.modules.laboratory.application.dto.LaboratoryDtos.OfferingView;
import tz.healthcare.modules.laboratory.application.dto.LaboratoryDtos.OrderList;
import tz.healthcare.modules.laboratory.application.dto.LaboratoryDtos.OrderView;
import tz.healthcare.modules.laboratory.application.dto.LaboratoryDtos.TestList;
import tz.healthcare.modules.laboratory.application.dto.LaboratoryDtos.TestView;
import tz.healthcare.modules.laboratory.application.dto.LaboratoryDtos.Value;
import tz.healthcare.modules.laboratory.application.dto.LaboratoryDtos.LabWorkplaceList;
import tz.healthcare.modules.laboratory.application.service.LaboratoryService;

/** Laboratory referrals and results. Who may do or see what is decided in the service. */
@RestController
@RequestMapping("/api/v1")
@PreAuthorize("isAuthenticated()")
class LaboratoryController {

	record LabTestRequest(@NotBlank @Size(max = 32) String code, @NotBlank @Size(max = 120) String name,
			@NotBlank @Size(max = 60) String specimenType, @Size(max = 500) String preparation) {
	}

	record OfferingRequest(@NotNull @Min(0) @Max(100000000) Integer priceTzs, @NotNull Boolean offered) {
	}

	record LabOrderRequest(@NotNull UUID facilityId, @NotEmpty @Size(max = 10) List<@NotNull UUID> testIds) {
	}

	record SpecimenRejectionRequest(@NotNull @Pattern(regexp = "^[A-Z_]{1,32}$") String reason) {
	}

	record ValueRequest(@NotBlank @Size(max = 80) String analyte, @NotBlank @Size(max = 200) String value,
			@Size(max = 30) String unit, @Size(max = 60) String referenceRange) {
	}

	record ResultRequest(@NotEmpty @Size(max = 40) List<@NotNull @Valid ValueRequest> values,
			@Pattern(regexp = "^[A-Z_]{1,32}$") String correctionReason) {
	}

	record AuthorisationRequest(@Min(1) @Max(20) int version, @NotNull Boolean critical) {
	}

	record AcknowledgementRequest(@Min(1) @Max(20) int version) {
	}

	private final LaboratoryService laboratory;

	LaboratoryController(LaboratoryService laboratory) {
		this.laboratory = laboratory;
	}

	@PostMapping("/admin/lab-tests")
	@PreAuthorize("hasAuthority('SERVICE_CATALOGUE_AUTHOR')")
	@ResponseStatus(HttpStatus.CREATED)
	TestView createTest(@Valid @RequestBody LabTestRequest r) {
		return laboratory.createTest(new NewTest(r.code(), r.name(), r.specimenType(), r.preparation()));
	}

	@GetMapping("/admin/lab-tests")
	@PreAuthorize("hasAnyAuthority('SERVICE_CATALOGUE_AUTHOR', 'SERVICE_CATALOGUE_APPROVE')")
	TestList testsForReview() {
		return laboratory.testsForReview();
	}

	@PostMapping("/admin/lab-tests/{id}/approval")
	@PreAuthorize("hasAuthority('SERVICE_CATALOGUE_APPROVE')")
	TestView approveTest(@PathVariable UUID id) {
		return laboratory.approveTest(id);
	}

	@PostMapping("/admin/lab-tests/{id}/withdrawal")
	@PreAuthorize("hasAuthority('SERVICE_CATALOGUE_APPROVE')")
	TestView withdrawTest(@PathVariable UUID id) {
		return laboratory.withdrawTest(id);
	}

	@GetMapping("/lab-tests")
	TestList activeTests() {
		return laboratory.activeTests();
	}

	@PutMapping("/laboratories/{facilityId}/tests/{testId}")
	OfferingView offer(@PathVariable UUID facilityId, @PathVariable UUID testId, @Valid @RequestBody OfferingRequest r) {
		return laboratory.offer(facilityId, testId, r.priceTzs(), r.offered());
	}

	@GetMapping("/laboratories/{facilityId}/tests")
	OfferingList offerings(@PathVariable UUID facilityId) {
		return laboratory.offerings(facilityId);
	}

	@PostMapping("/encounters/{encounterId}/lab-orders")
	@ResponseStatus(HttpStatus.CREATED)
	OrderView order(@PathVariable UUID encounterId, @Valid @RequestBody LabOrderRequest r) {
		return laboratory.order(encounterId, r.facilityId(), r.testIds());
	}

	@GetMapping("/encounters/{encounterId}/lab-orders")
	OrderList forEncounter(@PathVariable UUID encounterId) {
		return laboratory.forEncounter(encounterId);
	}

	@GetMapping("/patients/me/lab-orders")
	OrderList mine() {
		return laboratory.mine();
	}

	@PostMapping("/lab-orders/{id}/cancellation")
	OrderView cancel(@PathVariable UUID id) {
		return laboratory.cancel(id);
	}

	@GetMapping("/professionals/me/critical-lab-results")
	OrderList criticalResults() {
		return laboratory.awaitingAcknowledgement();
	}

	@GetMapping("/laboratories/mine")
	LabWorkplaceList workplaces() {
		return laboratory.workplaces();
	}

	@GetMapping("/laboratories/{facilityId}/orders")
	OrderList queue(@PathVariable UUID facilityId) {
		return laboratory.queue(facilityId);
	}

	@PostMapping("/lab-orders/{id}/specimens")
	@ResponseStatus(HttpStatus.CREATED)
	OrderView collect(@PathVariable UUID id) {
		return laboratory.collect(id);
	}

	@PostMapping("/lab-specimens/{id}/receipt")
	OrderView receive(@PathVariable UUID id) {
		return laboratory.decideSpecimen(id, null);
	}

	@PostMapping("/lab-specimens/{id}/rejection")
	OrderView reject(@PathVariable UUID id, @Valid @RequestBody SpecimenRejectionRequest r) {
		return laboratory.decideSpecimen(id, r.reason());
	}

	@PostMapping("/lab-orders/{id}/results/{testId}")
	@ResponseStatus(HttpStatus.CREATED)
	OrderView enter(@PathVariable UUID id, @PathVariable UUID testId, @Valid @RequestBody ResultRequest r) {
		return laboratory.enter(id, testId,
				r.values().stream().map(v -> new Value(v.analyte(), v.value(), v.unit(), v.referenceRange())).toList(),
				r.correctionReason());
	}

	@PostMapping("/lab-orders/{id}/results/{testId}/authorisation")
	OrderView authorise(@PathVariable UUID id, @PathVariable UUID testId, @Valid @RequestBody AuthorisationRequest r) {
		return laboratory.authorise(id, testId, r.version(), r.critical());
	}

	@PostMapping("/lab-orders/{id}/results/{testId}/acknowledgement")
	OrderView acknowledge(@PathVariable UUID id, @PathVariable UUID testId, @Valid @RequestBody AcknowledgementRequest r) {
		return laboratory.acknowledge(id, testId, r.version());
	}
}
