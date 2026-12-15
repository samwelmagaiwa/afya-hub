package tz.healthcare.modules.payment.application.service;

import java.time.Instant;
import java.util.List;
import java.util.Map;
import java.util.UUID;

import org.springframework.stereotype.Service;

import tz.healthcare.modules.payment.application.port.PaymentProvider;
import tz.healthcare.modules.payment.application.port.PaymentProvider.CallbackEvent;
import tz.healthcare.modules.payment.application.port.PaymentProvider.DisputeState;
import tz.healthcare.modules.payment.domain.enums.DisputeStatus;
import tz.healthcare.modules.payment.domain.enums.PaymentStatus;
import tz.healthcare.modules.payment.domain.model.Dispute;
import tz.healthcare.modules.payment.domain.model.PaymentIntent;
import tz.healthcare.modules.payment.domain.repository.PaymentRepository;
import tz.healthcare.modules.payment.domain.repository.PaymentRepository.LedgerLine;
import tz.healthcare.modules.payment.domain.repository.RefundRepository;
import tz.healthcare.shared.audit.AuditEntry;
import tz.healthcare.shared.audit.AuditOutcome;
import tz.healthcare.shared.audit.AuditRecorder;

/**
 * Disputes (chargebacks) the provider reports. Only a verified callback can open or close one, and the provider's own
 * answer decides its state. An open dispute blocks refunds; a lost one books the loss once. Threat model:
 * docs/security/PHASE5B_THREAT_MODEL.md B5 to B7. Runs inside the callback's transaction.
 */
@Service
public class DisputeService {

	private final PaymentRepository payments;
	private final RefundRepository refunds;
	private final AuditRecorder audit;

	DisputeService(PaymentRepository payments, RefundRepository refunds, AuditRecorder audit) {
		this.payments = payments;
		this.refunds = refunds;
		this.audit = audit;
	}

	String onCallback(PaymentProvider provider, CallbackEvent event, Instant now) {
		PaymentIntent intent = payments.lockByMerchantReference(event.merchantReference()).orElse(null);
		if (intent == null) {
			audit.record(AuditEntry.of("PAYMENT_WEBHOOK_IGNORED", AuditOutcome.FAILURE, null, "payment-webhook",
					provider.code(), Map.of("reason", "unknown-reference")));
			return "IGNORED";
		}
		if (!intent.provider().equals(provider.code()) || !event.currency().equals(intent.currency()) || event.amount() < 1
				|| event.amount() > intent.totalAmount() || intent.status() != PaymentStatus.SUCCEEDED) {
			audit.record(AuditEntry.of("PAYMENT_WEBHOOK_REJECTED", AuditOutcome.DENIED, null, "payment", intent.id().toString(),
					Map.of("reason", "dispute-mismatch")));
			return "REJECTED";
		}
		DisputeState state = provider.queryDispute(event.referenceId());
		if (state == DisputeState.UNKNOWN) {
			audit.record(AuditEntry.of("PAYMENT_NOT_CONFIRMED", AuditOutcome.FAILURE, null, "payment", intent.id().toString(),
					Map.of()));
			return "IGNORED";
		}
		Dispute existing = refunds.findDispute(provider.code(), event.referenceId()).orElse(null);
		if (existing == null) {
			Dispute created = new Dispute(UUID.randomUUID(), intent.id(), provider.code(), event.referenceId(), event.amount(),
					event.currency(), DisputeStatus.OPEN, now, null, now);
			refunds.insertDispute(created);
			audit.record(AuditEntry.of("PAYMENT_DISPUTE_OPENED", AuditOutcome.SUCCESS, null, "payment", intent.id().toString(),
					Map.of("amount", String.valueOf(event.amount()))));
			if (state != DisputeState.OPEN) {
				close(created, intent, state, now);
			}
			return "PROCESSED";
		}
		if (!existing.intentId().equals(intent.id()) || existing.amount() != event.amount()) {
			audit.record(AuditEntry.of("PAYMENT_WEBHOOK_REJECTED", AuditOutcome.DENIED, null, "payment", intent.id().toString(),
					Map.of("reason", "dispute-mismatch")));
			return "REJECTED";
		}
		if (existing.status() != DisputeStatus.OPEN || state == DisputeState.OPEN) {
			return "IGNORED";
		}
		close(existing, intent, state, now);
		return "PROCESSED";
	}

	private void close(Dispute dispute, PaymentIntent intent, DisputeState state, Instant now) {
		DisputeStatus to = state == DisputeState.LOST ? DisputeStatus.LOST : DisputeStatus.WON;
		if (!refunds.closeDispute(dispute.id(), to, now)) {
			return;
		}
		if (to == DisputeStatus.LOST) {
			// The gateway takes the money back. Until a contract says who bears it, the platform does.
			payments.post(UUID.randomUUID(), intent.id(), null, dispute.id(), List.of(
					new LedgerLine("DISPUTE_LOSSES", null, dispute.amount(), 0),
					new LedgerLine("GATEWAY_RECEIVABLE", null, 0, dispute.amount())), now);
		}
		audit.record(AuditEntry.of(to == DisputeStatus.LOST ? "PAYMENT_DISPUTE_LOST" : "PAYMENT_DISPUTE_WON",
				AuditOutcome.SUCCESS, null, "payment", intent.id().toString(),
				Map.of("amount", String.valueOf(dispute.amount()))));
	}
}
