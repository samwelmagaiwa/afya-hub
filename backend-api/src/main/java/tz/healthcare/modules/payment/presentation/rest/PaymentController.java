package tz.healthcare.modules.payment.presentation.rest;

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
import jakarta.validation.constraints.NotNull;
import jakarta.validation.constraints.Size;
import tz.healthcare.modules.payment.application.dto.PaymentDtos.PaymentView;
import tz.healthcare.modules.payment.application.service.PaymentService;

/** Paying for an appointment. The request names the appointment and nothing else: the amount is the stored price. */
@RestController
@RequestMapping("/api/v1/payments")
@PreAuthorize("isAuthenticated()")
class PaymentController {

	private final PaymentService payments;

	PaymentController(PaymentService payments) {
		this.payments = payments;
	}

	record CreateIntentRequest(@NotNull UUID appointmentId) {
	}

	@PostMapping("/intents")
	@ResponseStatus(HttpStatus.CREATED)
	PaymentView create(@Valid @RequestBody CreateIntentRequest r,
			@RequestHeader(name = "Idempotency-Key", required = false) @Size(max = 64) String idempotencyKey) {
		return payments.create(r.appointmentId(), idempotencyKey);
	}

	@GetMapping("/{id}")
	PaymentView get(@PathVariable UUID id) {
		return payments.get(id);
	}
}
