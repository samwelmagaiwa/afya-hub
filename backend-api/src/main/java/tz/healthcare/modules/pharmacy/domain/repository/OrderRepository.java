package tz.healthcare.modules.pharmacy.domain.repository;

import java.time.Instant;
import java.time.LocalDate;
import java.util.List;
import java.util.Optional;
import java.util.UUID;

import tz.healthcare.modules.pharmacy.domain.model.Order;

public interface OrderRepository {

	/** Serialises work on one thing (a patient, an order, a shelf) until the transaction ends. */
	void lock(String key);

	void insert(Order order);

	Optional<Order> find(UUID id);

	List<Order> ofPatient(UUID patientUserId, int limit);

	/** A patient's orders created after the instant that have no final event. */
	List<Order> unfinishedOfPatient(UUID patientUserId, Instant createdAfter);

	/** Orders of a pharmacy created after the instant that have no final event, newest first. */
	List<Order> unfinishedOfFacility(UUID facilityId, Instant createdAfter, int limit);

	/** False if this had already happened to the order. */
	boolean recordEvent(UUID orderId, String event, UUID by, Instant at, String reason);

	void insertQuote(UUID orderId, int line, int quantity, int unitPriceTzs);

	record Batch(String batchNumber, int free, int unitPriceTzs) {
	}

	/** Batches that may be given out now, earliest expiry first, with what is not held for another order. */
	List<Batch> freeBatches(UUID facilityId, UUID medicineId, LocalDate today, Instant confirmedAfter, Instant now);

	void reserve(UUID orderId, UUID facilityId, UUID medicineId, String batchNumber, int quantity, Instant expiresAt);

	record Held(UUID medicineId, String batchNumber, int quantity) {
	}

	List<Held> held(UUID orderId);

	/** True if anything held for the order is now recalled or expired. */
	boolean heldStockUnusable(UUID orderId, LocalDate today);

	/** Takes what was handed over off the shelf figures and keeps the change in the history. */
	void deduct(UUID facilityId, UUID medicineId, String batchNumber, int quantity, UUID by, Instant at);

	void insertCode(UUID orderId, String codeEnc);

	Optional<String> code(UUID orderId);

	int codeFailures(UUID orderId);

	void insertCodeFailure(UUID orderId, UUID by, Instant at);
}
