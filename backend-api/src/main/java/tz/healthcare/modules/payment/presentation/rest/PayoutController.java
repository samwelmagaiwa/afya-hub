package tz.healthcare.modules.payment.presentation.rest;

import java.util.UUID;

import org.springframework.http.HttpStatus;
import org.springframework.security.access.prepost.PreAuthorize;
import org.springframework.web.bind.annotation.DeleteMapping;
import org.springframework.web.bind.annotation.GetMapping;
import org.springframework.web.bind.annotation.PathVariable;
import org.springframework.web.bind.annotation.PostMapping;
import org.springframework.web.bind.annotation.PutMapping;
import org.springframework.web.bind.annotation.RequestBody;
import org.springframework.web.bind.annotation.RequestHeader;
import org.springframework.web.bind.annotation.RequestMapping;
import org.springframework.web.bind.annotation.RequestParam;
import org.springframework.web.bind.annotation.ResponseStatus;
import org.springframework.web.bind.annotation.RestController;

import jakarta.validation.Valid;
import jakarta.validation.constraints.DecimalMax;
import jakarta.validation.constraints.DecimalMin;
import jakarta.validation.constraints.Max;
import jakarta.validation.constraints.Min;
import jakarta.validation.constraints.NotNull;
import jakarta.validation.constraints.Size;
import java.math.BigDecimal;
import tz.healthcare.modules.payment.application.dto.PaymentDtos.ItemsView;
import tz.healthcare.modules.payment.application.dto.PaymentDtos.PayoutAccountView;
import tz.healthcare.modules.payment.application.dto.PaymentDtos.PayoutBalanceView;
import tz.healthcare.modules.payment.application.dto.PaymentDtos.PayoutView;
import tz.healthcare.modules.payment.application.service.PayoutAccountService;
import tz.healthcare.modules.payment.application.service.PayoutService;
import tz.healthcare.shared.validation.WholeAmount;

/**
 * A professional's own payouts: what can be withdrawn, where it goes, asking for it and cancelling. Only the caller's own rows
 * are reachable; there is no id of another professional in any route. A professional's rights come from the rights table by
 * profession and are checked in the service, as for appointments. Threat model: docs/security/PHASE5C_THREAT_MODEL.md C1-C4.
 */
@RestController
@RequestMapping("/api/v1/payouts")
@PreAuthorize("isAuthenticated()")
class PayoutController {

	private final PayoutService payouts;
	private final PayoutAccountService accounts;

	PayoutController(PayoutService payouts, PayoutAccountService accounts) {
		this.payouts = payouts;
		this.accounts = accounts;
	}

	record SetDestinationRequest(@NotNull @Size(min = 9, max = 20) String phoneNumber) {
	}

	record RequestPayoutRequest(@NotNull @DecimalMin("1") @DecimalMax("10000000") BigDecimal amount) {
	}

	@GetMapping("/balance")
	PayoutBalanceView balance() {
		return payouts.balance();
	}

	@GetMapping("/account")
	PayoutAccountView account() {
		return accounts.get();
	}

	@PutMapping("/account")
	PayoutAccountView setAccount(@Valid @RequestBody SetDestinationRequest r) {
		return accounts.set(r.phoneNumber());
	}

	@DeleteMapping("/account/pending")
	PayoutAccountView cancelPending() {
		return accounts.cancelPending();
	}

	@PostMapping
	@ResponseStatus(HttpStatus.CREATED)
	PayoutView request(@Valid @RequestBody RequestPayoutRequest r,
			@RequestHeader(name = "Idempotency-Key", required = false) @Size(max = 64) String idempotencyKey) {
		return payouts.request(WholeAmount.of(r.amount(), "amount"), idempotencyKey);
	}

	@GetMapping
	ItemsView<PayoutView> mine(@RequestParam(defaultValue = "20") @Min(1) @Max(50) int limit,
			@RequestParam(defaultValue = "0") @Min(0) @Max(10000) int offset) {
		return payouts.mine(limit, offset);
	}

	@PostMapping("/{id}/cancel")
	PayoutView cancel(@PathVariable UUID id) {
		return payouts.cancel(id);
	}
}
