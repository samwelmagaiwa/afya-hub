package tz.healthcare.modules.pharmacy.presentation.rest;

import java.util.List;
import java.util.UUID;

import org.springframework.http.HttpStatus;
import org.springframework.security.access.prepost.PreAuthorize;
import org.springframework.web.bind.annotation.GetMapping;
import org.springframework.web.bind.annotation.PathVariable;
import org.springframework.web.bind.annotation.PostMapping;
import org.springframework.web.bind.annotation.RequestBody;
import org.springframework.web.bind.annotation.RequestHeader;
import org.springframework.web.bind.annotation.RequestMapping;
import org.springframework.web.bind.annotation.ResponseStatus;
import org.springframework.web.bind.annotation.RestController;

import jakarta.validation.Valid;
import jakarta.validation.constraints.Max;
import jakarta.validation.constraints.Min;
import jakarta.validation.constraints.NotEmpty;
import jakarta.validation.constraints.NotNull;
import jakarta.validation.constraints.Pattern;
import jakarta.validation.constraints.Size;

import tz.healthcare.modules.pharmacy.application.dto.OrderDtos.LineAnswer;
import tz.healthcare.modules.pharmacy.application.dto.OrderDtos.NewLine;
import tz.healthcare.modules.pharmacy.application.dto.OrderDtos.NewOrder;
import tz.healthcare.modules.pharmacy.application.dto.OrderDtos.OrderList;
import tz.healthcare.modules.pharmacy.application.dto.OrderDtos.OrderView;
import tz.healthcare.modules.pharmacy.application.service.OrderService;
import tz.healthcare.shared.idempotency.IdempotencyKey;

/** Pharmacy orders. Who may see or act on an order is decided in the service. */
@RestController
@RequestMapping("/api/v1")
@PreAuthorize("isAuthenticated()")
class OrderController {

	record OrderLineRequest(@NotNull UUID medicineId, @Min(1) @Max(20) int quantity) {
	}

	record OrderRequest(@NotNull UUID facilityId, UUID shareId, @NotNull @Pattern(regexp = "^(PICKUP|DELIVERY)$") String fulfilment,
			@Size(max = 200) String address, @Size(max = 16) String phone,
			@NotEmpty @Size(max = 10) List<@NotNull @Valid OrderLineRequest> lines) {
	}

	record AnswerRequest(@Min(1) @Max(10) int line, @Min(0) @Max(20) int quantity) {
	}

	record DecisionRequest(@Size(max = 10) List<@NotNull @Valid AnswerRequest> lines,
			@Pattern(regexp = "^[A-Z_]{1,32}$") String rejectionReason) {
	}

	record HandoverRequest(@NotNull @Pattern(regexp = "^[0-9]{6}$") String code) {
	}

	private final OrderService orders;

	OrderController(OrderService orders) {
		this.orders = orders;
	}

	@PostMapping("/pharmacy-orders")
	@ResponseStatus(HttpStatus.CREATED)
	OrderView place(@Valid @RequestBody OrderRequest r,
			@RequestHeader(name = IdempotencyKey.HEADER, required = false) String key) {
		return orders.place(new NewOrder(r.facilityId(), r.shareId(), "DELIVERY".equals(r.fulfilment()), r.address(),
				r.phone(), r.lines().stream().map(l -> new NewLine(l.medicineId(), l.quantity())).toList()), key);
	}

	@GetMapping("/patients/me/pharmacy-orders")
	OrderList mine() {
		return orders.mine();
	}

	@GetMapping("/patients/me/pharmacy-orders/{id}")
	OrderView get(@PathVariable UUID id) {
		return orders.get(id);
	}

	@PostMapping("/pharmacy-orders/{id}/confirmation")
	OrderView confirm(@PathVariable UUID id) {
		return orders.confirm(id);
	}

	@PostMapping("/pharmacy-orders/{id}/cancellation")
	OrderView cancel(@PathVariable UUID id) {
		return orders.cancel(id);
	}

	@GetMapping("/pharmacies/{facilityId}/orders")
	OrderList queue(@PathVariable UUID facilityId) {
		return orders.queue(facilityId);
	}

	@GetMapping("/pharmacy-orders/{id}/review")
	OrderView review(@PathVariable UUID id) {
		return orders.review(id);
	}

	@PostMapping("/pharmacy-orders/{id}/decision")
	OrderView decide(@PathVariable UUID id, @Valid @RequestBody DecisionRequest r) {
		return orders.decide(id,
				r.lines() == null ? null : r.lines().stream().map(a -> new LineAnswer(a.line(), a.quantity())).toList(),
				r.rejectionReason());
	}

	@PostMapping("/pharmacy-orders/{id}/ready")
	OrderView ready(@PathVariable UUID id) {
		return orders.ready(id);
	}

	@PostMapping("/pharmacy-orders/{id}/handover")
	OrderView handover(@PathVariable UUID id, @Valid @RequestBody HandoverRequest r) {
		return orders.handover(id, r.code());
	}
}
