package tz.healthcare.modules.pharmacy.application.dto;

import java.time.Instant;
import java.time.LocalDate;
import java.util.List;
import java.util.UUID;

/** Commands and views for dispensing. No view carries a patient's name; the client never names a medicine. */
public final class PharmacyDtos {

	private PharmacyDtos() {
	}

	/** {@code line} is the position of the item on the prescription, starting at 1. */
	public record DispensedLine(int line, int quantity, String batchNumber, LocalDate expiryDate) {
	}

	public record DispenseCommand(List<DispensedLine> lines, boolean counselled, boolean confirmsPrescriptionReviewed) {
	}

	public record DispensingView(UUID id, Instant dispensedAt, String pharmacistName, boolean counselled,
			List<DispensedLine> lines) {
	}

	/** What the patient sees of a share they made. */
	public record ShareView(UUID id, UUID prescriptionId, UUID facilityId, String facilityName, String status,
			Instant sharedAt, Instant expiresAt, String rejectionReason, List<DispensingView> dispensings) {
	}

	public record ShareList(List<ShareView> items) {
	}

	/** A pharmacy the caller dispenses at. Public facility facts only. */
	public record PharmacyRef(UUID facilityId, String name, String addressText) {
	}

	public record PharmacyList(List<PharmacyRef> items) {
	}

	/** One waiting prescription at a counter. No medicine is named until the pharmacist opens it. */
	public record QueueEntry(UUID shareId, String status, String patientReference, String prescriberName,
			String professionCode, Instant sharedAt, Instant expiresAt, int itemCount) {
	}

	public record Queue(List<QueueEntry> items) {
	}

	public record PharmacyItem(int line, String medicine, String strength, String form, String route, String dose,
			String frequency, int durationDays, int quantity, String quantityUnit, String instructions,
			int dispensedQuantity, int remainingQuantity) {
	}

	/** What the pharmacist sees: the minimum needed to dispense. {@code dispensings} are this pharmacy's own only. */
	public record PharmacyShareView(UUID id, String status, String patientReference, String prescriberName,
			String professionCode, Instant issuedAt, Instant prescriptionExpiresAt, Instant expiresAt,
			List<PharmacyItem> items, List<DispensingView> dispensings) {
	}
}
