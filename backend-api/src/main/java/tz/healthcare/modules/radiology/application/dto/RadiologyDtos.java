package tz.healthcare.modules.radiology.application.dto;

import java.time.Instant;
import java.util.List;
import java.util.UUID;

public final class RadiologyDtos {

	private RadiologyDtos() {
	}

	public record NewExamination(String code, String name, String modality, String preparation) {
	}

	public record ExaminationView(UUID id, String code, String name, String modality, String preparation, String status) {
	}

	public record ExaminationList(List<ExaminationView> items) {
	}

	public record ImagingOfferingView(ExaminationView examination, int priceTzs, boolean offered) {
	}

	public record ImagingOfferingList(List<ImagingOfferingView> items) {
	}

	/** {@code studyId} identifies the study in the centre's own image system. It is not an address. */
	public record ReportContent(String studyId, String findings, String conclusion) {
	}

	public record ImagingReportView(int version, ReportContent content, boolean critical, boolean acknowledged,
			String correctionReason, String reporterName, Instant reportedAt) {
	}

	/** {@code report} is null until this reader may see one. */
	public record ImagingOrderView(UUID id, UUID encounterId, UUID facilityId, String centreName, String patientId,
			String clinicianName, ExaminationView examination, String status, Instant createdAt, Instant scheduledFor,
			Instant performedAt, ImagingReportView report) {
	}

	public record ImagingOrderList(List<ImagingOrderView> items) {
	}

	/** A facility where the signed-in person works for this service. */
	public record ImagingWorkplace(UUID facilityId, String name, String addressText) {
	}

	public record ImagingWorkplaceList(List<ImagingWorkplace> items) {
	}
}
