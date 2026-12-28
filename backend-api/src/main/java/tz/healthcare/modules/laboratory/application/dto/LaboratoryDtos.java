package tz.healthcare.modules.laboratory.application.dto;

import java.time.Instant;
import java.util.List;
import java.util.UUID;

public final class LaboratoryDtos {

	private LaboratoryDtos() {
	}

	public record NewTest(String code, String name, String specimenType, String preparation) {
	}

	public record TestView(UUID id, String code, String name, String specimenType, String preparation, String status) {
	}

	public record TestList(List<TestView> items) {
	}

	public record OfferingView(TestView test, int priceTzs, boolean offered) {
	}

	public record OfferingList(List<OfferingView> items) {
	}

	/** One measured thing. The unit and reference range are the laboratory's own statement. */
	public record Value(String analyte, String value, String unit, String referenceRange) {
	}

	public record SpecimenView(UUID id, String accession, Instant collectedAt, String state, String rejectionReason) {
	}

	/**
	 * @param authorised   false only ever appears to the laboratory
	 * @param acknowledged by the referring clinician; only meaningful for a critical result
	 */
	public record ResultView(int version, List<Value> values, boolean critical, boolean authorised, boolean acknowledged,
			String correctionReason, Instant enteredAt, Instant authorisedAt) {
	}

	/** {@code result} is null until this reader may see one. */
	public record OrderTestView(UUID testId, String code, String name, ResultView result) {
	}

	public record OrderView(UUID id, UUID encounterId, UUID facilityId, String laboratoryName, String patientId,
			String clinicianName, String status, Instant createdAt, List<SpecimenView> specimens, List<OrderTestView> tests) {
	}

	public record OrderList(List<OrderView> items) {
	}

	/** A facility where the signed-in person works for this service. */
	public record LabWorkplace(UUID facilityId, String name, String addressText) {
	}

	public record LabWorkplaceList(List<LabWorkplace> items) {
	}
}
