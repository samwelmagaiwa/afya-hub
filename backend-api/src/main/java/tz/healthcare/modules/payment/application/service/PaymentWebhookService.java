package tz.healthcare.modules.payment.application.service;

import java.time.Clock;
import java.time.Instant;
import java.util.List;
import java.util.Map;
import java.util.UUID;

import org.springframework.stereotype.Service;
import org.springframework.transaction.annotation.Transactional;

import tz.healthcare.modules.payment.application.port.PaymentProvider;
import tz.healthcare.modules.payment.application.port.PaymentProvider.CallbackEvent;
import tz.healthcare.modules.payment.application.port.PaymentProvider.ProviderStatus;
import tz.healthcare.modules.payment.domain.enums.PaymentStatus;
import tz.healthcare.modules.payment.domain.model.PaymentIntent;
import tz.healthcare.modules.payment.domain.repository.PaymentRepository;
import tz.healthcare.modules.payment.domain.repository.PaymentRepository.LedgerLine;
import tz.healthcare.shared.audit.AuditEntry;
import tz.healthcare.shared.audit.AuditOutcome;
import tz.healthcare.shared.audit.AuditRecorder;
import tz.healthcare.shared.ports.AppointmentPayments;

/**
 * The provider's callbacks. A callback is a claim: it is accepted only with a valid signature, once per event id, for a
 * known reference with the exact amount and currency, and a success only after the provider itself confirms it. The
 * status change, its history and the ledger posting happen in one transaction. Threat model:
 * docs/security/PHASE5A_THREAT_MODEL.md D6 to D8.
 */
@Service
public class PaymentWebhookService {

	public enum Result {
		PROCESSED, DUPLICATE, IGNORED, BAD_SIGNATURE, UNKNOWN_PROVIDER, MALFORMED
	}

	private final PaymentRepository repository;
	private final PaymentProviders providers;
	private final AppointmentPayments appointments;
	private final AuditRecorder audit;
	private final RefundService refunds;
	private final DisputeService disputes;
	private final PayoutService payoutService;
	private final Clock clock = Clock.systemUTC();

	PaymentWebhookService(PaymentRepository repository, PaymentProviders providers, AppointmentPayments appointments,
			AuditRecorder audit, RefundService refunds, DisputeService disputes, PayoutService payoutService) {
		this.payoutService = payoutService;
		this.repository = repository;
		this.providers = providers;
		this.appointments = appointments;
		this.audit = audit;
		this.refunds = refunds;
		this.disputes = disputes;
	}

	@Transactional("paymentsTx")
	public Result receive(String providerCode, String signature, byte[] body) {
		var found = providers.find(providerCode);
		if (found.isEmpty()) {
			return Result.UNKNOWN_PROVIDER;
		}
		PaymentProvider provider = found.get();
		Instant now = clock.instant();
		if (!provider.verifySignature(signature, body, now)) {
			// Nothing of the request is recorded: not the body, not the header.
			audit.record(AuditEntry.of("PAYMENT_WEBHOOK_REJECTED", AuditOutcome.DENIED, null, "payment-webhook",
					provider.code(), Map.of("reason", "signature")));
			return Result.BAD_SIGNATURE;
		}
		var parsed = provider.parse(body);
		if (parsed.isEmpty()) {
			audit.record(AuditEntry.of("PAYMENT_WEBHOOK_REJECTED", AuditOutcome.DENIED, null, "payment-webhook",
					provider.code(), Map.of("reason", "format")));
			return Result.MALFORMED;
		}
		CallbackEvent event = parsed.get();
		boolean fresh = repository.insertEvent(provider.code(), event.eventId(), event.merchantReference(),
				event.claimedStatus(), now);
		if (!fresh && repository.eventOutcome(provider.code(), event.eventId()).filter(o -> !"RECEIVED".equals(o)).isPresent()) {
			return Result.DUPLICATE;
		}
		String outcome = switch (event.type()) {
			case "REFUND" -> refunds.onCallback(provider, event, now);
			case "DISPUTE" -> disputes.onCallback(provider, event, now);
			case "PAYOUT" -> payoutService.onCallback(provider, event, now);
			default -> process(provider, event, now);
		};
		repository.finishEvent(provider.code(), event.eventId(), outcome, now);
		return "PROCESSED".equals(outcome) ? Result.PROCESSED : Result.IGNORED;
	}

	private String process(PaymentProvider provider, CallbackEvent event, Instant now) {
		var locked = repository.lockByMerchantReference(event.merchantReference());
		if (locked.isEmpty()) {
			audit.record(AuditEntry.of("PAYMENT_WEBHOOK_IGNORED", AuditOutcome.FAILURE, null, "payment-webhook",
					provider.code(), Map.of("reason", "unknown-reference")));
			return "IGNORED";
		}
		PaymentIntent intent = locked.get();
		if (!intent.provider().equals(provider.code()) || event.amount() != intent.totalAmount()
				|| !event.currency().equals(intent.currency())) {
			audit.record(AuditEntry.of("PAYMENT_WEBHOOK_REJECTED", AuditOutcome.DENIED, null, "payment",
					intent.id().toString(), Map.of("reason", "mismatch")));
			return "REJECTED";
		}
		return switch (event.claimedStatus()) {
			case "SUCCEEDED" -> succeed(provider, intent, now);
			case "FAILED" -> fail(provider, intent, now);
			default -> "IGNORED";
		};
	}

	private String succeed(PaymentProvider provider, PaymentIntent intent, Instant now) {
		// The callback only says it was paid. The provider is asked, and its answer is the one that counts.
		if (provider.queryStatus(intent.providerReference()) != ProviderStatus.SUCCEEDED) {
			audit.record(AuditEntry.of("PAYMENT_NOT_CONFIRMED", AuditOutcome.FAILURE, null, "payment",
					intent.id().toString(), Map.of()));
			return "IGNORED";
		}
		if (intent.status() != PaymentStatus.SUCCEEDED) {
			if (!repository.transition(intent.id(), PaymentStatus.SUCCEEDED.allowedFrom(), PaymentStatus.SUCCEEDED, now)) {
				return "IGNORED";
			}
			repository.appendHistory(intent.id(), intent.status(), PaymentStatus.SUCCEEDED, "PROVIDER_CALLBACK", null, now);
			repository.post(UUID.randomUUID(), intent.id(), ledgerLines(intent), now);
			audit.record(AuditEntry.of("PAYMENT_SUCCEEDED", AuditOutcome.SUCCESS, null, "payment", intent.id().toString(),
					Map.of("total", String.valueOf(intent.totalAmount()), "after", intent.status().name())));
		}
		// Repeated until it holds: a callback that is retried finishes a confirmation that was cut short.
		if (appointments.markPaid(intent.appointmentId()) == AppointmentPayments.Result.NOT_PAYABLE
				&& repository.setFollowUp(intent.id(), "REFUND_REQUIRED")) {
			audit.record(AuditEntry.of("PAYMENT_REFUND_REQUIRED", AuditOutcome.SUCCESS, null, "payment",
					intent.id().toString(), Map.of("reason", "appointment-not-payable")));
		}
		return "PROCESSED";
	}

	private String fail(PaymentProvider provider, PaymentIntent intent, Instant now) {
		if (!intent.status().live() || provider.queryStatus(intent.providerReference()) != ProviderStatus.FAILED) {
			return "IGNORED";
		}
		if (!repository.transition(intent.id(), PaymentStatus.FAILED.allowedFrom(), PaymentStatus.FAILED, now)) {
			return "IGNORED";
		}
		repository.appendHistory(intent.id(), intent.status(), PaymentStatus.FAILED, "PROVIDER_CALLBACK", null, now);
		audit.record(AuditEntry.of("PAYMENT_FAILED", AuditOutcome.SUCCESS, null, "payment", intent.id().toString(), Map.of()));
		return "PROCESSED";
	}

	/** Debits equal credits: the gateway owes the platform the whole amount, which is owed on to the provider less any fee. */
	private static List<LedgerLine> ledgerLines(PaymentIntent i) {
		if (i.taxAmount() != 0) {
			throw new IllegalStateException("Taxes are not posted in this slice.");
		}
		long toProvider = i.totalAmount() - i.platformFeeAmount();
		java.util.ArrayList<LedgerLine> lines = new java.util.ArrayList<>();
		lines.add(new LedgerLine("GATEWAY_RECEIVABLE", null, i.totalAmount(), 0));
		lines.add(new LedgerLine("PAYABLE_PROVIDER", i.professionalId(), 0, toProvider));
		if (i.platformFeeAmount() > 0) {
			lines.add(new LedgerLine("PLATFORM_REVENUE", null, 0, i.platformFeeAmount()));
		}
		return lines;
	}
}
