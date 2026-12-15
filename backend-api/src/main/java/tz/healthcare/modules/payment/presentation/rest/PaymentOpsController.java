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
import org.springframework.web.bind.annotation.RequestParam;
import org.springframework.web.bind.annotation.ResponseStatus;
import org.springframework.web.bind.annotation.RestController;

import jakarta.validation.Valid;
import jakarta.validation.constraints.DecimalMax;
import jakarta.validation.constraints.DecimalMin;
import jakarta.validation.constraints.Max;
import jakarta.validation.constraints.Min;
import jakarta.validation.constraints.NotNull;
import jakarta.validation.constraints.Pattern;
import jakarta.validation.constraints.Size;
import java.math.BigDecimal;
import tz.healthcare.modules.payment.application.dto.PaymentDtos.AdminPaymentDetail;
import tz.healthcare.modules.payment.application.dto.PaymentDtos.AdminPaymentView;
import tz.healthcare.modules.payment.application.dto.PaymentDtos.DisputeView;
import tz.healthcare.modules.payment.application.dto.PaymentDtos.ExceptionView;
import tz.healthcare.modules.payment.application.dto.PaymentDtos.ItemsView;
import tz.healthcare.modules.payment.application.dto.PaymentDtos.RefundView;
import tz.healthcare.modules.payment.application.dto.PaymentDtos.StatementView;
import tz.healthcare.modules.payment.application.service.PaymentOpsService;
import tz.healthcare.modules.payment.application.service.RefundService;
import tz.healthcare.shared.validation.WholeAmount;

/**
 * Staff routes for money going back and for reconciliation. Each route names the one permission it needs; a support agent
 * requests refunds, a platform administrator decides them and resolves exceptions. Staff see ids, amounts and states only.
 * Threat model: docs/security/PHASE5B_THREAT_MODEL.md B1, B9.
 */
@RestController
@RequestMapping("/api/v1/admin")
@PreAuthorize("isAuthenticated()")
class PaymentOpsController {

	private final PaymentOpsService ops;
	private final RefundService refunds;

	PaymentOpsController(PaymentOpsService ops, RefundService refunds) {
		this.ops = ops;
		this.refunds = refunds;
	}

	record RequestRefundRequest(@NotNull @DecimalMin("1") @DecimalMax("10000000") BigDecimal amount, @NotNull @Pattern(regexp = "SERVICE_ISSUE|DUPLICATE_PAYMENT|GOODWILL|OTHER") String reason,
			@NotNull @Size(min = 1, max = 200) String note) {
	}

	record DecisionRequest(@NotNull @Size(min = 1, max = 10) String decision, @Size(max = 200) String note) {
	}

	record ResolutionRequest(@NotNull @Size(min = 1, max = 200) String note) {
	}

	@GetMapping("/payments")
	@PreAuthorize("hasAuthority('PAYMENT_OPS_VIEW')")
	ItemsView<AdminPaymentView> payments(@RequestParam(required = false) @Pattern(regexp = "INITIATED|PENDING|SUCCEEDED|FAILED|EXPIRED") String status,
			@RequestParam(required = false) @Size(max = 20) String followUp,
			@RequestParam(defaultValue = "20") @Min(1) @Max(50) int limit,
			@RequestParam(defaultValue = "0") @Min(0) @Max(10_000) int offset) {
		return ops.payments(status, followUp, limit, offset);
	}

	@GetMapping("/payments/{id}")
	@PreAuthorize("hasAuthority('PAYMENT_OPS_VIEW')")
	AdminPaymentDetail payment(@PathVariable UUID id) {
		return ops.payment(id);
	}

	@PostMapping("/payments/{id}/refunds")
	@PreAuthorize("hasAuthority('REFUND_REQUEST')")
	@ResponseStatus(HttpStatus.CREATED)
	RefundView requestRefund(@PathVariable UUID id, @Valid @RequestBody RequestRefundRequest r,
			@RequestHeader(name = "Idempotency-Key", required = false) @Size(max = 64) String idempotencyKey) {
		return refunds.request(id, WholeAmount.of(r.amount(), "amount"), r.reason(), r.note(), idempotencyKey);
	}

	@GetMapping("/refunds")
	@PreAuthorize("hasAuthority('PAYMENT_OPS_VIEW')")
	ItemsView<RefundView> refunds(@RequestParam(required = false) @Pattern(regexp = "REQUESTED|APPROVED|SUBMITTED|SUCCEEDED|FAILED|REJECTED") String status,
			@RequestParam(defaultValue = "20") @Min(1) @Max(50) int limit,
			@RequestParam(defaultValue = "0") @Min(0) @Max(10_000) int offset) {
		return ops.refunds(status, limit, offset);
	}

	@GetMapping("/refunds/{id}")
	@PreAuthorize("hasAuthority('PAYMENT_OPS_VIEW')")
	RefundView refund(@PathVariable UUID id) {
		return ops.refund(id);
	}

	@PostMapping("/refunds/{id}/decision")
	@PreAuthorize("hasAuthority('REFUND_DECIDE')")
	RefundView decide(@PathVariable UUID id, @Valid @RequestBody DecisionRequest r) {
		return refunds.decide(id, r.decision(), r.note());
	}

	@GetMapping("/disputes")
	@PreAuthorize("hasAuthority('PAYMENT_OPS_VIEW')")
	ItemsView<DisputeView> disputes(@RequestParam(required = false) @Pattern(regexp = "OPEN|WON|LOST") String status,
			@RequestParam(defaultValue = "20") @Min(1) @Max(50) int limit,
			@RequestParam(defaultValue = "0") @Min(0) @Max(10_000) int offset) {
		return ops.disputes(status, limit, offset);
	}

	@GetMapping("/reconciliation/exceptions")
	@PreAuthorize("hasAuthority('PAYMENT_OPS_VIEW')")
	ItemsView<ExceptionView> exceptions(@RequestParam(required = false) @Size(max = 10) String status,
			@RequestParam(defaultValue = "20") @Min(1) @Max(50) int limit,
			@RequestParam(defaultValue = "0") @Min(0) @Max(10_000) int offset) {
		return ops.exceptions(status, limit, offset);
	}

	@PostMapping("/reconciliation/exceptions/{id}/resolution")
	@PreAuthorize("hasAuthority('PAYMENT_EXCEPTION_RESOLVE')")
	ExceptionView resolve(@PathVariable UUID id, @Valid @RequestBody ResolutionRequest r) {
		return ops.resolve(id, r.note());
	}

	@GetMapping("/reconciliation/statements")
	@PreAuthorize("hasAuthority('PAYMENT_OPS_VIEW')")
	ItemsView<StatementView> statements(@RequestParam(defaultValue = "30") @Min(1) @Max(50) int limit) {
		return ops.statements(limit);
	}
}
