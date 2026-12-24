package tz.healthcare.modules.pharmacy.domain.repository;

import java.time.Instant;
import java.util.List;
import java.util.Optional;
import java.util.UUID;

import tz.healthcare.modules.pharmacy.domain.enums.RejectionReason;
import tz.healthcare.modules.pharmacy.domain.enums.ShareOutcome;
import tz.healthcare.modules.pharmacy.domain.model.Dispensing;
import tz.healthcare.modules.pharmacy.domain.model.PrescriptionShare;
import tz.healthcare.shared.idempotency.IdempotencyKey;

/** Shares, closures and dispensings. All append-only. */
public interface PharmacyRepository {

	/** Serialises every change that concerns one prescription until the current transaction ends. */
	void lockPrescription(UUID prescriptionId);

	Optional<IdempotencyKey.Stored> findIdempotent(UUID userId, String key);

	void storeIdempotent(UUID userId, String key, String requestHash, UUID resourceId, Instant at);

	void insertShare(PrescriptionShare share);

	Optional<PrescriptionShare> findShare(UUID shareId);

	List<PrescriptionShare> sharesOfPrescription(UUID prescriptionId);

	List<PrescriptionShare> sharesOfPatient(UUID patientId, int limit);

	/** Not closed and not expired at {@code now}, oldest first. */
	List<PrescriptionShare> unclosedSharesOfFacility(UUID facilityId, Instant now, int limit);

	/** False if the share was already closed. */
	boolean insertClosure(UUID shareId, ShareOutcome outcome, RejectionReason reason, UUID closedBy, Instant at);

	void insertDispensing(Dispensing dispensing);

	List<Dispensing> dispensingsOfPrescription(UUID prescriptionId);
}
