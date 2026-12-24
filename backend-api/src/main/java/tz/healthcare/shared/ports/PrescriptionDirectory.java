package tz.healthcare.shared.ports;

import java.time.Instant;
import java.util.List;
import java.util.Optional;
import java.util.UUID;

/**
 * Outbound port implemented by the clinical module. The pharmacy module uses it to read one prescription it has already
 * been given the right to see, without reading the clinical tables or holding a copy of what was prescribed. The answer
 * is health information: the caller authorizes first and audits.
 */
public interface PrescriptionDirectory {

	Optional<PrescriptionRef> find(UUID prescriptionId);

	/**
	 * @param active false once cancelled or expired
	 * @param lines  in the order they were prescribed; a line is named by its position, starting at 1
	 */
	record PrescriptionRef(UUID id, UUID patientId, UUID subjectId, String subjectPublicId, String prescriberName,
			String professionCode, Instant issuedAt, Instant expiresAt, boolean active, List<Line> lines) {
	}

	record Line(String medicine, String strength, String form, String route, String dose, String frequency,
			int durationDays, int quantity, String quantityUnit, String instructions) {
	}
}
