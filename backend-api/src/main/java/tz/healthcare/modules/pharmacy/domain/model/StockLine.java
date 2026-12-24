package tz.healthcare.modules.pharmacy.domain.model;

import java.time.Instant;
import java.time.LocalDate;
import java.util.UUID;

/** What one pharmacy says it has of one batch. */
public record StockLine(UUID facilityId, UUID medicineId, String batchNumber, LocalDate expiryDate, int quantity,
		int unitPriceTzs, UUID verifiedBy, Instant verifiedAt) {
}
