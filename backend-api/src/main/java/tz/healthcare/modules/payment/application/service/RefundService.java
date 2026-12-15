package tz.healthcare.modules.payment.application.service;

import java.time.Clock;
import java.time.Instant;
import java.util.ArrayList;
import java.util.EnumSet;
import java.util.List;
import java.util.Map;
import java.util.UUID;

import org.springframework.stereotype.Service;
import org.springframework.transaction.annotation.Propagation;
import org.springframework.transaction.annotation.Transactional;

import tz.healthcare.modules.payment.application.dto.PaymentDtos.RefundView;
import tz.healthcare.modules.payment.application.port.PaymentProvider;
import tz.healthcare.modules.payment.application.port.PaymentProvider.CallbackEvent;
import tz.healthcare.modules.payment.application.port.PaymentProvider.ProviderStatus;
import tz.healthcare.modules.payment.domain.enums.PaymentStatus;
import tz.healthcare.modules.payment.domain.enums.RefundReason;
import tz.healthcare.modules.payment.domain.enums.RefundStatus;
import tz.healthcare.modules.payment.domain.model.PaymentIntent;
import tz.healthcare.modules.payment.domain.model.PaymentSummary;
import tz.healthcare.modules.payment.domain.model.Refund;
import tz.healthcare.modules.payment.domain.repository.PaymentRepository;
import tz.healthcare.modules.payment.domain.repository.PaymentRepository.LedgerLine;
import tz.healthcare.modules.payment.domain.repository.RefundRepository;
import tz.healthcare.shared.audit.AuditEntry;
import tz.healthcare.shared.audit.AuditOutcome;
import tz.healthcare.shared.audit.AuditRecorder;
import tz.healthcare.shared.crypto.FieldCipher;
import tz.healthcare.shared.error.DomainExceptions.Forbidden;
import tz.healthcare.shared.error.DomainExceptions.NotFound;
import tz.healthcare.shared.error.DomainExceptions.RuleViolation;
import tz.healthcare.shared.idempotency.IdempotencyKey;
import tz.healthcare.shared.security.Actor;
import tz.healthcare.shared.security.CurrentActor;
import tz.healthcare.shared.validation.PlainText;

/**
 * Sending money back. A support agent requests, a different platform administrator approves, and the provider confirms;
 * the system also refunds on its own when a paid appointment is cancelled. Every change locks the payment first, so
 * refunds take turns and can never add up to more than was paid. Threat model:
 * docs/security/PHASE5B_THREAT_MODEL.md B1 to B6.
 */
@Service
public class RefundService {

	static final long MAX_AMOUNT = 10_000_000;
	private static final int MAX_NOTE = 200;

	private final PaymentRepository payments;
	private final RefundRepository refunds;
	private final PaymentProviders providers;
	private final PaymentProperties properties;
	private final AuditRecorder audit;
	private final FieldCipher cipher;
	private final Clock clock = Clock.systemUTC();

	RefundService(PaymentRepository payments, RefundRepository refunds, PaymentProviders providers,
			PaymentProperties properties, AuditRecorder audit, FieldCipher cipher) {
		this.payments = payments;
		this.refunds = refunds;
		this.providers = providers;
		this.properties = properties;
		this.audit = audit;
		this.cipher = cipher;
	}

	/** A support agent asks for money to go back. Nothing is sent until a different person approves. */
	@Transactional("paymentsTx")
	public RefundView request(UUID paymentId, long amount, String reasonName, String note, String idempotencyKey) {
		Actor actor = CurrentActor.require();
		String key = IdempotencyKey.validate(idempotencyKey);
		if (key == null) {
			throw new RuleViolation("An Idempotency-Key header is required.");
		}
		RefundReason reason = RefundReason.parse(reasonName);
		if (reason == null || !reason.chosenByStaff()) {
			throw new RuleViolation("Choose a reason from the list.");
		}
		if (amount < 1 || amount > MAX_AMOUNT) {
			throw new RuleViolation("The amount must be a whole number of shillings, at least 1.");
		}
		String text = cleanNote(note, true, "A note explaining the refund is required.");
		String hash = cipher.blindIndex("refund.request|" + paymentId + "|" + amount + "|" + reason + "|" + text);
		var prior = payments.findIdempotent(actor.userId(), key);
		if (prior.isPresent()) {
			IdempotencyKey.requireSameRequest(prior.get(), hash);
			return refunds.find(prior.get().resourceId()).map(r -> RefundView.of(r, actor.userId()))
					.orElseThrow(() -> new NotFound("Refund not found."));
		}
		PaymentIntent intent = payments.lock(paymentId).orElseThrow(() -> new NotFound("Payment not found."));
		requireRefundable(intent, refunds.summary(intent.id()), amount);
		Instant now = clock.instant();
		Refund refund = new Refund(UUID.randomUUID(), intent.id(), amount, intent.currency(), reason, false,
				RefundStatus.REQUESTED, actor.userId(), null, text, null, newMerchantReference(), null, now, now, null, null,
				null);
		refunds.insert(refund);
		refunds.appendHistory(refund.id(), null, RefundStatus.REQUESTED, "STAFF", reason.name(), now);
		payments.storeIdempotent(actor.userId(), key, hash, refund.id(), now);
		audit.record(AuditEntry.of("PAYMENT_REFUND_REQUESTED", AuditOutcome.SUCCESS, actor.userId(), "refund",
				refund.id().toString(), Map.of("amount", String.valueOf(amount), "reason", reason.name())));
		return RefundView.of(refund, actor.userId());
	}

	/**
	 * A platform administrator approves or rejects a request. The person who asked cannot decide it. The first decision
	 * stands: deciding again returns the refund as it is. Approval sends the refund to the provider in the same step.
	 */
	@Transactional("paymentsTx")
	public RefundView decide(UUID refundId, String decision, String note) {
		Actor actor = CurrentActor.require();
		boolean approve = "APPROVE".equals(decision);
		if (!approve && !"REJECT".equals(decision)) {
			throw new RuleViolation("The decision must be APPROVE or REJECT.");
		}
		String text = cleanNote(note, !approve, "A reason for rejecting is required.");
		Refund found = refunds.find(refundId).orElseThrow(() -> new NotFound("Refund not found."));
		PaymentIntent intent = payments.lock(found.intentId()).orElseThrow(() -> new NotFound("Refund not found."));
		Refund refund = refunds.lock(refundId).orElseThrow(() -> new NotFound("Refund not found."));
		if (refund.status() != RefundStatus.REQUESTED) {
			return RefundView.of(refund, actor.userId());
		}
		if (actor.userId().equals(refund.requestedBy())) {
			throw new Forbidden("Access is denied.");
		}
		Instant now = clock.instant();
		if (!approve) {
			refunds.decide(refund.id(), RefundStatus.REJECTED, actor.userId(), text, now);
			refunds.appendHistory(refund.id(), RefundStatus.REQUESTED, RefundStatus.REJECTED, "STAFF", null, now);
			audit.record(AuditEntry.of("PAYMENT_REFUND_REJECTED", AuditOutcome.SUCCESS, actor.userId(), "refund",
					refund.id().toString(), Map.of()));
			return RefundView.of(refunds.find(refund.id()).orElseThrow(), actor.userId());
		}
		PaymentProvider provider = providers.find(intent.provider())
				.orElseThrow(() -> new RuleViolation("Payments are not available right now."));
		PaymentSummary summary = refunds.summary(intent.id());
		if (intent.status() != PaymentStatus.SUCCEEDED || summary.disputeOpen()) {
			throw new RuleViolation("This payment cannot be refunded now.");
		}
		refunds.decide(refund.id(), RefundStatus.APPROVED, actor.userId(), text, now);
		refunds.appendHistory(refund.id(), RefundStatus.REQUESTED, RefundStatus.APPROVED, "STAFF", null, now);
		audit.record(AuditEntry.of("PAYMENT_REFUND_APPROVED", AuditOutcome.SUCCESS, actor.userId(), "refund",
				refund.id().toString(), Map.of("amount", String.valueOf(refund.amount()))));
		submit(refunds.find(refund.id()).orElseThrow(), intent, provider, "STAFF", actor.userId(), now);
		return RefundView.of(refunds.find(refund.id()).orElseThrow(), actor.userId());
	}

	/**
	 * Refunds what is left of a payment whose appointment can no longer use it. In its own transaction, so one payment
	 * that fails does not stop the others. False if nothing was refunded: switched off, no provider, a dispute, money
	 * already on its way, or too many earlier automatic attempts failed.
	 */
	@Transactional(value = "paymentsTx", propagation = Propagation.REQUIRES_NEW)
	public boolean refundAutomatically(UUID paymentId, RefundReason reason) {
		if (!properties.autoRefundEnabled()) {
			return false;
		}
		PaymentIntent intent = payments.lock(paymentId).orElse(null);
		if (intent == null || intent.status() != PaymentStatus.SUCCEEDED || !"REFUND_REQUIRED".equals(intent.followUp())) {
			return false;
		}
		PaymentProvider provider = providers.find(intent.provider()).orElse(null);
		PaymentSummary summary = refunds.summary(intent.id());
		long refundable = summary.refundable(intent.totalAmount());
		boolean onItsWay = refunds.findByIntent(intent.id()).stream().anyMatch(
				r -> EnumSet.of(RefundStatus.REQUESTED, RefundStatus.APPROVED, RefundStatus.SUBMITTED).contains(r.status()));
		if (provider == null || summary.disputeOpen() || refundable <= 0 || onItsWay
				|| refunds.countFailedAutomatic(intent.id()) >= properties.autoRefundMaxFailures()) {
			return false;
		}
		Instant now = clock.instant();
		Refund refund = new Refund(UUID.randomUUID(), intent.id(), refundable, intent.currency(), reason, true,
				RefundStatus.APPROVED, null, null, null, null, newMerchantReference(), null, now, now, null, null, null);
		refunds.insert(refund);
		refunds.appendHistory(refund.id(), null, RefundStatus.APPROVED, "SYSTEM", reason.name(), now);
		audit.record(AuditEntry.of("PAYMENT_REFUND_AUTOMATIC", AuditOutcome.SUCCESS, null, "refund", refund.id().toString(),
				Map.of("amount", String.valueOf(refundable), "reason", reason.name())));
		submit(refund, intent, provider, "SYSTEM", null, now);
		return true;
	}

	/** The provider's refund callback. A claim: it counts only after the provider confirms it. */
	String onCallback(PaymentProvider provider, CallbackEvent event, Instant now) {
		var found = refunds.findByMerchantReference(event.merchantReference());
		if (found.isEmpty()) {
			audit.record(AuditEntry.of("PAYMENT_WEBHOOK_IGNORED", AuditOutcome.FAILURE, null, "payment-webhook",
					provider.code(), Map.of("reason", "unknown-refund")));
			return "IGNORED";
		}
		PaymentIntent intent = payments.lock(found.get().intentId()).orElse(null);
		Refund refund = intent == null ? null : refunds.lock(found.get().id()).orElse(null);
		if (refund == null) {
			return "IGNORED";
		}
		if (!intent.provider().equals(provider.code()) || event.amount() != refund.amount()
				|| !event.currency().equals(refund.currency())) {
			audit.record(AuditEntry.of("PAYMENT_WEBHOOK_REJECTED", AuditOutcome.DENIED, null, "refund", refund.id().toString(),
					Map.of("reason", "mismatch")));
			return "REJECTED";
		}
		if (refund.status() != RefundStatus.SUBMITTED) {
			return "IGNORED";
		}
		ProviderStatus answer = provider.queryRefund(refund.providerRefundReference());
		return switch (event.claimedStatus()) {
			case "SUCCEEDED" -> answer == ProviderStatus.SUCCEEDED ? succeed(refund, intent, now) : notConfirmed(refund);
			case "FAILED" -> answer == ProviderStatus.FAILED ? fail(refund, now) : notConfirmed(refund);
			default -> "IGNORED";
		};
	}

	private String succeed(Refund refund, PaymentIntent intent, Instant now) {
		if (!refunds.finish(refund.id(), RefundStatus.SUCCEEDED, now)) {
			return "IGNORED";
		}
		refunds.appendHistory(refund.id(), RefundStatus.SUBMITTED, RefundStatus.SUCCEEDED, "PROVIDER_CALLBACK", null, now);
		payments.post(UUID.randomUUID(), intent.id(), refund.id(), null, refundLines(intent, refund.amount()), now);
		if (refunds.summary(intent.id()).refunded() >= intent.totalAmount()) {
			payments.clearFollowUp(intent.id());
		}
		audit.record(AuditEntry.of("PAYMENT_REFUND_SUCCEEDED", AuditOutcome.SUCCESS, null, "refund", refund.id().toString(),
				Map.of("amount", String.valueOf(refund.amount()))));
		return "PROCESSED";
	}

	private String fail(Refund refund, Instant now) {
		if (!refunds.finish(refund.id(), RefundStatus.FAILED, now)) {
			return "IGNORED";
		}
		refunds.appendHistory(refund.id(), RefundStatus.SUBMITTED, RefundStatus.FAILED, "PROVIDER_CALLBACK", null, now);
		audit.record(AuditEntry.of("PAYMENT_REFUND_FAILED", AuditOutcome.FAILURE, null, "refund", refund.id().toString(), Map.of()));
		return "PROCESSED";
	}

	private String notConfirmed(Refund refund) {
		audit.record(AuditEntry.of("PAYMENT_NOT_CONFIRMED", AuditOutcome.FAILURE, null, "refund", refund.id().toString(), Map.of()));
		return "IGNORED";
	}

	private void submit(Refund refund, PaymentIntent intent, PaymentProvider provider, String actorKind, UUID actorUserId,
			Instant now) {
		String providerRef = provider.createRefund(refund.merchantRefundReference(), intent.providerReference(),
				refund.amount(), refund.currency());
		refunds.markSubmitted(refund.id(), providerRef, now);
		refunds.appendHistory(refund.id(), RefundStatus.APPROVED, RefundStatus.SUBMITTED, actorKind, null, now);
		audit.record(AuditEntry.of("PAYMENT_REFUND_SUBMITTED", AuditOutcome.SUCCESS, actorUserId, "refund",
				refund.id().toString(), Map.of()));
	}

	private static void requireRefundable(PaymentIntent intent, PaymentSummary summary, long amount) {
		if (intent.status() != PaymentStatus.SUCCEEDED) {
			throw new RuleViolation("Only a paid payment can be refunded.");
		}
		if (summary.disputeOpen()) {
			throw new RuleViolation("This payment is in dispute. Refunds wait for the result.");
		}
		if (amount > summary.refundable(intent.totalAmount())) {
			throw new RuleViolation("The amount is more than can still be refunded.");
		}
	}

	/**
	 * Money back: the provider's share leaves what is owed to the provider, the fee share (none yet) leaves platform
	 * revenue, and the gateway owes the platform that much less. Debits equal credits.
	 */
	static List<LedgerLine> refundLines(PaymentIntent i, long amount) {
		long fee = i.platformFeeAmount() * amount / i.totalAmount();
		List<LedgerLine> lines = new ArrayList<>();
		lines.add(new LedgerLine("PAYABLE_PROVIDER", i.professionalId(), amount - fee, 0));
		if (fee > 0) {
			lines.add(new LedgerLine("PLATFORM_REVENUE", null, fee, 0));
		}
		lines.add(new LedgerLine("GATEWAY_RECEIVABLE", null, 0, amount));
		return lines;
	}

	private static String newMerchantReference() {
		return "AFR" + UUID.randomUUID().toString().replace("-", "").toUpperCase();
	}

	private static String cleanNote(String note, boolean required, String missing) {
		String text = note == null ? "" : note.strip();
		if (text.isEmpty()) {
			if (required) {
				throw new RuleViolation(missing);
			}
			return null;
		}
		if (text.length() > MAX_NOTE) {
			throw new RuleViolation("The note is too long.");
		}
		return PlainText.check(text);
	}
}
