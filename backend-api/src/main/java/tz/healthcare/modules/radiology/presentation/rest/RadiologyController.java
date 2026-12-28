package tz.healthcare.modules.radiology.presentation.rest;

import java.time.Instant;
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
import jakarta.validation.constraints.NotNull;
import jakarta.validation.constraints.Pattern;
import jakarta.validation.constraints.Size;

import tz.healthcare.modules.radiology.application.dto.RadiologyDtos.ExaminationList;
import tz.healthcare.modules.radiology.application.dto.RadiologyDtos.ExaminationView;
import tz.healthcare.modules.radiology.application.dto.RadiologyDtos.ImagingOfferingList;
import tz.healthcare.modules.radiology.application.dto.RadiologyDtos.ImagingOfferingView;
import tz.healthcare.modules.radiology.application.dto.RadiologyDtos.ImagingOrderList;
import tz.healthcare.modules.radiology.application.dto.RadiologyDtos.ImagingOrderView;
import tz.healthcare.modules.radiology.application.dto.RadiologyDtos.NewExamination;
import tz.healthcare.modules.radiology.application.dto.RadiologyDtos.ReportContent;
import tz.healthcare.modules.radiology.application.dto.RadiologyDtos.ImagingWorkplaceList;
import tz.healthcare.modules.radiology.application.service.RadiologyService;

/** Radiology referrals and reports. Who may do or see what is decided in the service. */
@RestController
@RequestMapping("/api/v1")
@PreAuthorize("isAuthenticated()")
class RadiologyController {

	record ImagingExaminationRequest(@NotBlank @Size(max = 32) String code, @NotBlank @Size(max = 120) String name,
			@NotNull @Pattern(regexp = "^[A-Z]{1,16}$") String modality, @Size(max = 500) String preparation) {
	}

	record ImagingOfferingRequest(@NotNull @Min(0) @Max(100000000) Integer priceTzs, @NotNull Boolean offered) {
	}

	record ImagingOrderRequest(@NotNull UUID facilityId, @NotNull UUID examinationId) {
	}

	record ImagingScheduleRequest(@NotNull Instant scheduledFor) {
	}

	record ImagingPerformanceRequest(@NotNull Boolean confirmsSafetyScreening) {
	}

	record ImagingReportRequest(@NotBlank @Size(max = 64) String studyId, @NotBlank @Size(max = 8000) String findings,
			@NotBlank @Size(max = 2000) String conclusion, @NotNull Boolean critical,
			@Pattern(regexp = "^[A-Z_]{1,32}$") String correctionReason) {
	}

	record ImagingAcknowledgementRequest(@Min(1) @Max(10) int version) {
	}

	private final RadiologyService radiology;

	RadiologyController(RadiologyService radiology) {
		this.radiology = radiology;
	}

	@PostMapping("/admin/imaging-examinations")
	@PreAuthorize("hasAuthority('SERVICE_CATALOGUE_AUTHOR')")
	@ResponseStatus(HttpStatus.CREATED)
	ExaminationView createExamination(@Valid @RequestBody ImagingExaminationRequest r) {
		return radiology.createExamination(new NewExamination(r.code(), r.name(), r.modality(), r.preparation()));
	}

	@GetMapping("/admin/imaging-examinations")
	@PreAuthorize("hasAnyAuthority('SERVICE_CATALOGUE_AUTHOR', 'SERVICE_CATALOGUE_APPROVE')")
	ExaminationList examinationsForReview() {
		return radiology.examinationsForReview();
	}

	@PostMapping("/admin/imaging-examinations/{id}/approval")
	@PreAuthorize("hasAuthority('SERVICE_CATALOGUE_APPROVE')")
	ExaminationView approveExamination(@PathVariable UUID id) {
		return radiology.approveExamination(id);
	}

	@PostMapping("/admin/imaging-examinations/{id}/withdrawal")
	@PreAuthorize("hasAuthority('SERVICE_CATALOGUE_APPROVE')")
	ExaminationView withdrawExamination(@PathVariable UUID id) {
		return radiology.withdrawExamination(id);
	}

	@GetMapping("/imaging-examinations")
	ExaminationList activeExaminations() {
		return radiology.activeExaminations();
	}

	@PutMapping("/radiology-centres/{facilityId}/examinations/{examinationId}")
	ImagingOfferingView offer(@PathVariable UUID facilityId, @PathVariable UUID examinationId,
			@Valid @RequestBody ImagingOfferingRequest r) {
		return radiology.offer(facilityId, examinationId, r.priceTzs(), r.offered());
	}

	@GetMapping("/radiology-centres/{facilityId}/examinations")
	ImagingOfferingList offerings(@PathVariable UUID facilityId) {
		return radiology.offerings(facilityId);
	}

	@PostMapping("/encounters/{encounterId}/imaging-orders")
	@ResponseStatus(HttpStatus.CREATED)
	ImagingOrderView order(@PathVariable UUID encounterId, @Valid @RequestBody ImagingOrderRequest r) {
		return radiology.order(encounterId, r.facilityId(), r.examinationId());
	}

	@GetMapping("/encounters/{encounterId}/imaging-orders")
	ImagingOrderList forEncounter(@PathVariable UUID encounterId) {
		return radiology.forEncounter(encounterId);
	}

	@GetMapping("/patients/me/imaging-orders")
	ImagingOrderList mine() {
		return radiology.mine();
	}

	@PostMapping("/imaging-orders/{id}/cancellation")
	ImagingOrderView cancel(@PathVariable UUID id) {
		return radiology.cancel(id);
	}

	@GetMapping("/professionals/me/critical-imaging-reports")
	ImagingOrderList criticalReports() {
		return radiology.awaitingAcknowledgement();
	}

	@GetMapping("/radiology-centres/mine")
	ImagingWorkplaceList workplaces() {
		return radiology.workplaces();
	}

	@GetMapping("/radiology-centres/{facilityId}/orders")
	ImagingOrderList queue(@PathVariable UUID facilityId) {
		return radiology.queue(facilityId);
	}

	@PostMapping("/imaging-orders/{id}/schedule")
	ImagingOrderView schedule(@PathVariable UUID id, @Valid @RequestBody ImagingScheduleRequest r) {
		return radiology.schedule(id, r.scheduledFor());
	}

	@PostMapping("/imaging-orders/{id}/performance")
	ImagingOrderView perform(@PathVariable UUID id, @Valid @RequestBody ImagingPerformanceRequest r) {
		return radiology.perform(id, r.confirmsSafetyScreening());
	}

	@PostMapping("/imaging-orders/{id}/reports")
	@ResponseStatus(HttpStatus.CREATED)
	ImagingOrderView report(@PathVariable UUID id, @Valid @RequestBody ImagingReportRequest r) {
		return radiology.report(id, new ReportContent(r.studyId(), r.findings(), r.conclusion()), r.critical(),
				r.correctionReason());
	}

	@PostMapping("/imaging-orders/{id}/acknowledgement")
	ImagingOrderView acknowledge(@PathVariable UUID id, @Valid @RequestBody ImagingAcknowledgementRequest r) {
		return radiology.acknowledge(id, r.version());
	}
}
