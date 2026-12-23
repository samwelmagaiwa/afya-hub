package tz.healthcare.modules.payment.presentation.rest;

import java.util.UUID;

import org.springframework.security.access.prepost.PreAuthorize;
import org.springframework.web.bind.annotation.GetMapping;
import org.springframework.web.bind.annotation.PathVariable;
import org.springframework.web.bind.annotation.PostMapping;
import org.springframework.web.bind.annotation.RequestBody;
import org.springframework.web.bind.annotation.RequestMapping;
import org.springframework.web.bind.annotation.RequestParam;
import org.springframework.web.bind.annotation.RestController;

import jakarta.validation.Valid;
import jakarta.validation.constraints.Max;
import jakarta.validation.constraints.Min;
import jakarta.validation.constraints.NotNull;
import jakarta.validation.constraints.Pattern;
import jakarta.validation.constraints.Size;
import tz.healthcare.modules.payment.application.dto.PaymentDtos.AdminPayoutView;
import tz.healthcare.modules.payment.application.dto.PaymentDtos.ItemsView;
import tz.healthcare.modules.payment.application.service.PayoutService;

/**
 * Staff routes for payouts: a support agent reviews, a different platform administrator decides. Each route names the one
 * permission it needs. Staff see ids, amounts, states, notes and the masked destination, never a full number or a name.
 * Threat model: docs/security/PHASE5C_THREAT_MODEL.md C1, C5, C10.
 */
@RestController
@RequestMapping("/api/v1/admin/payouts")
@PreAuthorize("isAuthenticated()")
class PayoutOpsController {

	private final PayoutService payouts;

	PayoutOpsController(PayoutService payouts) {
		this.payouts = payouts;
	}

	record ReviewRequest(@NotNull @Pattern(regexp = "RECOMMEND|REJECT") String decision, @Size(max = 200) String note) {
	}

	record DecisionRequest(@NotNull @Pattern(regexp = "APPROVE|REJECT") String decision, @Size(max = 200) String note) {
	}

	@GetMapping
	@PreAuthorize("hasAuthority('PAYMENT_OPS_VIEW')")
	ItemsView<AdminPayoutView> list(
			@RequestParam(required = false) @Pattern(regexp = "REQUESTED|REVIEWED|APPROVED|SUBMITTED|SUCCEEDED|FAILED|REJECTED|CANCELLED") String status,
			@RequestParam(defaultValue = "20") @Min(1) @Max(50) int limit,
			@RequestParam(defaultValue = "0") @Min(0) @Max(10_000) int offset) {
		return payouts.list(status, limit, offset);
	}

	@GetMapping("/{id}")
	@PreAuthorize("hasAuthority('PAYMENT_OPS_VIEW')")
	AdminPayoutView get(@PathVariable UUID id) {
		return payouts.get(id);
	}

	@PostMapping("/{id}/review")
	@PreAuthorize("hasAuthority('PAYOUT_REVIEW')")
	AdminPayoutView review(@PathVariable UUID id, @Valid @RequestBody ReviewRequest r) {
		return payouts.review(id, r.decision(), r.note());
	}

	@PostMapping("/{id}/decision")
	@PreAuthorize("hasAuthority('PAYOUT_DECIDE')")
	AdminPayoutView decide(@PathVariable UUID id, @Valid @RequestBody DecisionRequest r) {
		return payouts.decide(id, r.decision(), r.note());
	}
}
