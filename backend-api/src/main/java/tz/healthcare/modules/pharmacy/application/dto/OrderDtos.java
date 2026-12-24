package tz.healthcare.modules.pharmacy.application.dto;

import java.time.Instant;
import java.util.List;
import java.util.UUID;

import tz.healthcare.modules.pharmacy.application.dto.MedicineDtos.MedicineView;

public final class OrderDtos {

	private OrderDtos() {
	}

	public record NewLine(UUID medicineId, int quantity) {
	}

	public record NewOrder(UUID facilityId, UUID shareId, boolean delivery, String address, String phone,
			List<NewLine> lines) {
	}

	public record LineAnswer(int line, int quantity) {
	}

	public record DeliveryView(String address, String phone) {
	}

	public record OrderLineView(int line, MedicineView medicine, int quantity, Integer acceptedQuantity,
			Integer unitPriceTzs) {
	}

	/**
	 * @param handoverCode only ever filled for the patient, while stock is held
	 * @param delivery     only while the order is open
	 * @param respondBy    when the current step runs out; null once the order is over
	 */
	public record OrderView(UUID id, String status, UUID facilityId, String pharmacyName, String patientId, UUID shareId,
			String fulfilment, Instant createdAt, Instant respondBy, List<OrderLineView> lines, Long totalTzs,
			String rejectionReason, String handoverCode, DeliveryView delivery) {
	}

	public record OrderList(List<OrderView> items) {
	}
}
