package tz.healthcare.modules.pharmacy.domain.model;

import java.time.Instant;
import java.util.UUID;

import tz.healthcare.modules.pharmacy.domain.enums.DosageForm;
import tz.healthcare.modules.pharmacy.domain.enums.MedicineStatus;

public record Medicine(UUID id, String ingredient, String brand, String strength, DosageForm dosageForm, int packSize,
		String packUnit, boolean prescriptionRequired, boolean controlled, boolean restricted, UUID createdBy, Instant createdAt,
		MedicineStatus status) {

	/** Controlled and restricted products are recorded for reference only. */
	public boolean listable() {
		return status == MedicineStatus.ACTIVE && !controlled && !restricted;
	}
}
