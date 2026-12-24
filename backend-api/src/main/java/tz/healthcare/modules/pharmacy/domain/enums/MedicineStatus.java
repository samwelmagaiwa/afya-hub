package tz.healthcare.modules.pharmacy.domain.enums;

/** Derived from the recorded approval and withdrawal. Only an {@code ACTIVE} entry can be stocked or found. */
public enum MedicineStatus {
	DRAFT, ACTIVE, WITHDRAWN
}
