package tz.healthcare.modules.pharmacy.application.dto;

import java.time.Instant;
import java.time.LocalDate;
import java.util.List;
import java.util.UUID;

/** Commands and views for the catalogue, stock and search. A search answer never carries a quantity or a batch. */
public final class MedicineDtos {

	private MedicineDtos() {
	}

	public record NewMedicine(String ingredient, String brand, String strength, String dosageForm, int packSize,
			String packUnit, boolean prescriptionRequired, boolean controlled, boolean restricted) {
	}

	/** What anyone signed in may see of a listed product. */
	public record MedicineView(UUID id, String ingredient, String brand, String strength, String dosageForm, int packSize,
			String packUnit, boolean prescriptionRequired) {
	}

	public record MedicineList(List<MedicineView> items) {
	}

	/** The reviewers' view. */
	public record ReviewMedicineView(UUID id, String ingredient, String brand, String strength, String dosageForm,
			int packSize, String packUnit, boolean prescriptionRequired, boolean controlled, boolean restricted, String status,
			Instant createdAt, boolean createdByMe) {
	}

	public record ReviewMedicineList(List<ReviewMedicineView> items) {
	}

	public record StockUpdate(UUID medicineId, String batchNumber, LocalDate expiryDate, int quantity, int unitPriceTzs) {
	}

	/** A pharmacy's own stock, with exact quantities. */
	public record StockView(MedicineView medicine, String batchNumber, LocalDate expiryDate, int quantity, int unitPriceTzs,
			Instant verifiedAt, boolean recalled, boolean withdrawn, boolean expired, boolean stale) {
	}

	public record StockList(List<StockView> items) {
	}

	/** One pharmacy that says it has the medicine. {@code confirmedAt} is when it last said so. */
	public record AvailabilityView(UUID facilityId, String name, String addressText, double distanceKm, Boolean openNow,
			int unitPriceTzs, Instant confirmedAt, boolean stale) {
	}

	public record AvailabilityList(MedicineView medicine, List<AvailabilityView> items) {
	}
}
