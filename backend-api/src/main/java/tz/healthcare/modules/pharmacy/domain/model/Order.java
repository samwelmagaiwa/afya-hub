package tz.healthcare.modules.pharmacy.domain.model;

import java.time.Duration;
import java.time.Instant;
import java.util.List;
import java.util.Map;
import java.util.UUID;

import tz.healthcare.modules.pharmacy.domain.enums.OrderStatus;

/** An order with everything recorded about it. {@code deliveryEnc} is encrypted and bound to the order. */
public record Order(UUID id, UUID patientUserId, UUID patientId, String patientPublicId, UUID facilityId, UUID shareId,
		boolean delivery, String deliveryEnc, Instant createdAt, List<Item> items, Map<String, Event> events) {

	/** How long the pharmacy has to answer, and the patient to confirm. */
	public static final Duration ANSWER_WITHIN = Duration.ofHours(48);
	/** How long confirmed stock is held. */
	public static final Duration HELD_FOR = Duration.ofHours(24);

	/** A line, with the pharmacist's answer once there is one. */
	public record Item(int line, UUID medicineId, int quantity, Integer acceptedQuantity, Integer unitPriceTzs) {
	}

	public record Event(UUID by, Instant at, String reason) {
	}

	public OrderStatus status(Instant now) {
		if (events.containsKey("COMPLETED")) {
			return OrderStatus.COMPLETED;
		}
		if (events.containsKey("CANCELLED")) {
			return OrderStatus.CANCELLED;
		}
		if (events.containsKey("REJECTED")) {
			return OrderStatus.REJECTED;
		}
		Instant due = due();
		if (!now.isBefore(due)) {
			return events.containsKey("CONFIRMED") ? OrderStatus.EXPIRED : OrderStatus.LAPSED;
		}
		if (events.containsKey("READY")) {
			return OrderStatus.READY;
		}
		if (events.containsKey("CONFIRMED")) {
			return OrderStatus.CONFIRMED;
		}
		return events.containsKey("ACCEPTED") ? OrderStatus.ACCEPTED : OrderStatus.SUBMITTED;
	}

	/** When the current step runs out. */
	public Instant due() {
		Event confirmed = events.get("CONFIRMED");
		if (confirmed != null) {
			return confirmed.at().plus(HELD_FOR);
		}
		Event accepted = events.get("ACCEPTED");
		return (accepted == null ? createdAt : accepted.at()).plus(ANSWER_WITHIN);
	}
}
