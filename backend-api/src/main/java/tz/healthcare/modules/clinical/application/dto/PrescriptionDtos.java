package tz.healthcare.modules.clinical.application.dto;

import java.time.Instant;
import java.util.List;
import java.util.UUID;

/** Commands and views for prescriptions. Nothing here carries a patient, professional or facility id from the client. */
public final class PrescriptionDtos {

	private PrescriptionDtos() {
	}

	/** One line of a prescription. Free text for now; the rules are in {@code PrescriptionService}. */
	public record Item(String medicine, String strength, String form, String route, String dose, String frequency,
			int durationDays, int quantity, String quantityUnit, String instructions) {
	}

	public record IssueCommand(List<Item> items, Integer validForDays, UUID replacesPrescriptionId,
			boolean confirmsNoControlledMedicine) {
	}

	public record PrescriptionView(UUID id, UUID encounterId, String status, Instant issuedAt, Instant expiresAt,
			String prescriberName, String professionCode, String patientReference, UUID replacesPrescriptionId,
			Instant cancelledAt, String cancellationReason, List<Item> items) {
	}

	public record PrescriptionList(List<PrescriptionView> items) {
	}
}
