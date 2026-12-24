package tz.healthcare.modules.pharmacy.domain.repository;

import java.time.Instant;
import java.time.LocalDate;
import java.util.Collection;
import java.util.List;
import java.util.Optional;
import java.util.UUID;

import tz.healthcare.modules.pharmacy.domain.enums.MedicineStatus;
import tz.healthcare.modules.pharmacy.domain.model.Medicine;
import tz.healthcare.modules.pharmacy.domain.model.StockLine;

public interface MedicineRepository {

	/** False if the same product is already in the catalogue. */
	boolean insert(Medicine medicine);

	Optional<Medicine> find(UUID id);

	/** Newest first; every status when {@code status} is null. */
	List<Medicine> list(MedicineStatus status, int limit);

	/** Listable entries whose ingredient or brand contains the text. {@code likeText} is already escaped. */
	List<Medicine> search(String likeText, int limit);

	/** False if this event was already recorded for the entry. */
	boolean recordEvent(UUID medicineId, String event, UUID by, Instant at);

	/** False if the batch was already recalled. */
	boolean insertRecall(UUID medicineId, String batchNumber, UUID by, Instant at);

	boolean isRecalled(UUID medicineId, String batchNumber);

	/** True if any of these batch numbers is under recall for any medicine. */
	boolean anyRecalled(Collection<String> batchNumbers);

	/** Sets the current row and appends the change to the history. */
	void saveStock(StockLine line);

	record StockRow(StockLine line, Medicine medicine, boolean recalled) {
	}

	List<StockRow> stockOf(UUID facilityId, int limit);

	/** The lowest price and latest confirmation among a pharmacy's usable batches of one medicine. */
	record Offer(UUID facilityId, int unitPriceTzs, Instant verifiedAt) {
	}

	List<Offer> offers(UUID medicineId, Collection<UUID> facilityIds, LocalDate today, Instant confirmedAfter);
}
