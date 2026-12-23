package tz.healthcare.modules.payment.application.service;

import java.time.Clock;
import java.time.Duration;
import java.time.Instant;
import java.util.List;
import java.util.Map;
import java.util.UUID;

import org.springframework.stereotype.Service;
import org.springframework.transaction.annotation.Transactional;

import tz.healthcare.modules.payment.application.dto.PaymentDtos.AdminPayoutView;
import tz.healthcare.modules.payment.application.dto.PaymentDtos.ItemsView;
import tz.healthcare.modules.payment.application.dto.PaymentDtos.PayoutBalanceView;
import tz.healthcare.modules.payment.application.dto.PaymentDtos.PayoutView;
import tz.healthcare.modules.payment.application.port.PaymentProvider;
import tz.healthcare.modules.payment.application.port.PaymentProvider.CallbackEvent;
import tz.healthcare.modules.payment.application.port.PaymentProvider.ProviderStatus;
import tz.healthcare.modules.payment.domain.enums.PayoutStatus;
import tz.healthcare.modules.payment.domain.model.Payout;
import tz.healthcare.modules.payment.domain.model.PayoutAccount;
import tz.healthcare.modules.payment.domain.model.PayoutBalance;
import tz.healthcare.modules.payment.domain.repository.PaymentRepository;
import tz.healthcare.modules.payment.domain.repository.PaymentRepository.LedgerLine;
import tz.healthcare.modules.payment.domain.repository.PayoutRepository;
import tz.healthcare.shared.audit.AuditEntry;
import tz.healthcare.shared.audit.AuditOutcome;
import tz.healthcare.shared.audit.AuditRecorder;
import tz.healthcare.shared.crypto.FieldCipher;
import tz.healthcare.shared.error.DomainExceptions.Forbidden;
import tz.healthcare.shared.error.DomainExceptions.NotFound;
import tz.healthcare.shared.error.DomainExceptions.RuleViolation;
import tz.healthcare.shared.idempotency.IdempotencyKey;
import tz.healthcare.shared.model.NotificationKind;
import tz.healthcare.shared.security.Actor;
import tz.healthcare.shared.security.CurrentActor;
import tz.healthcare.shared.security.Permission;
import tz.healthcare.shared.validation.PlainText;

/**
 * Withdrawals by professionals (docs/security/PHASE5C_THREAT_MODEL.md C2, C3, C5, C7, C8). The professional asks, a support
 * agent reviews, a different platform administrator approves, and only then does money go to the provider. The professional's
 * destination row is locked whenever the balance is checked, so two requests cannot spend the same money.
 */
@Service
public class PayoutService {

	private static final int MAX_NOTE = 200;

	private final PayoutRepository payouts;
	private final PaymentRepository payments;
	private final PayoutAccountService accounts;
	private final PaymentProviders providers;
	private final PaymentProperties properties;
	private final AuditRecorder audit;
	private final FieldCipher cipher;
	private final Clock clock = Clock.systemUTC();

	PayoutService(PayoutRepository payouts, PaymentRepository payments, PayoutAccountService accounts, PaymentProviders providers,
			PaymentProperties properties, AuditRecorder audit, FieldCipher cipher) {
		this.payouts = payouts;
		this.payments = payments;
		this.accounts = accounts;
		this.providers = providers;
		this.properties = properties;
		this.audit = audit;
		this.cipher = cipher;
	}

	// ---- the professional ----

	@Transactional("paymentsTx")
	public PayoutBalanceView balance() {
		Actor actor = CurrentActor.require();
		UUID professionalId = accounts.ownProfessional(actor);
		Instant now = clock.instant();
		accounts.applyDue(professionalId, now);
		PayoutBalance b = payouts.balance(professionalId, cutoff(now));
		PayoutAccount account = payouts.findAccount(professionalId).orElse(null);
		var limits = properties.payouts();
		return new PayoutBalanceView(b.available(), b.inHold(), b.notCompleted(), b.disputed(), b.committed(), b.shortfall(),
				limits.minimum(), limits.maximum(), limits.holdDays(), account != null && account.hasActive(),
				payouts.hasOpenPayout(professionalId), "TZS");
	}

	@Transactional(value = "paymentsTx", readOnly = true)
	public ItemsView<PayoutView> mine(int limit, int offset) {
		UUID professionalId = accounts.ownProfessional(CurrentActor.require());
		return new ItemsView<>(payouts.listForProfessional(professionalId, limit, offset).stream().map(PayoutView::of).toList());
	}

	/** Asks to withdraw {@code amount} whole shillings. Needs an active destination, an Idempotency-Key and enough available money. */
	@Transactional("paymentsTx")
	public PayoutView request(long amount, String idempotencyKey) {
		Actor actor = CurrentActor.require();
		UUID professionalId = accounts.currentProfessional(actor, Permission.PAYOUT_MANAGE_OWN);
		String key = IdempotencyKey.validate(idempotencyKey);
		if (key == null) {
			throw new RuleViolation("An Idempotency-Key header is required.");
		}
		var limits = properties.payouts();
		if (!limits.enabled()) {
			throw new RuleViolation("Payouts are not available right now.");
		}
		if (amount < limits.minimum() || amount > limits.maximum()) {
			throw new RuleViolation("The amount must be between " + limits.minimum() + " and " + limits.maximum() + " shillings.");
		}
		String hash = cipher.blindIndex("payout.request|" + professionalId + "|" + amount);
		var prior = payments.findIdempotent(actor.userId(), key);
		if (prior.isPresent()) {
			IdempotencyKey.requireSameRequest(prior.get(), hash);
			return payouts.find(prior.get().resourceId()).map(PayoutView::of).orElseThrow(() -> new NotFound("Payout not found."));
		}
		Instant now = clock.instant();
		accounts.applyDue(professionalId, now);
		PayoutAccount account = payouts.lockAccount(professionalId)
				.filter(PayoutAccount::hasActive)
				.orElseThrow(() -> new RuleViolation("Set a payout number first. A new number can be used after a short wait."));
		if (payouts.hasOpenPayout(professionalId)) {
			throw new RuleViolation("You already have a payout in progress.");
		}
		PayoutBalance balance = payouts.balance(professionalId, cutoff(now));
		if (amount > balance.available()) {
			throw new RuleViolation("The amount is more than you can withdraw now.");
		}
		Payout payout = new Payout(UUID.randomUUID(), professionalId, actor.userId(), amount, "TZS", PayoutStatus.REQUESTED,
				account.activeVersion(), account.activeMask(), newMerchantReference(), null, null, null, null, null, null, null,
				null, now, now, null, null);
		payouts.insert(payout);
		payouts.appendHistory(payout.id(), null, PayoutStatus.REQUESTED, "PROFESSIONAL", null, now);
		payments.storeIdempotent(actor.userId(), key, hash, payout.id(), now);
		audit.record(AuditEntry.of("PAYOUT_REQUESTED", AuditOutcome.SUCCESS, actor.userId(), "payout", payout.id().toString(),
				Map.of("amount", String.valueOf(amount))));
		return PayoutView.of(payout);
	}

	/** The professional withdraws the request while nobody has approved it. Idempotent. */
	@Transactional("paymentsTx")
	public PayoutView cancel(UUID payoutId) {
		Actor actor = CurrentActor.require();
		UUID professionalId = accounts.ownProfessional(actor);
		Payout found = payouts.find(payoutId).filter(p -> p.professionalId().equals(professionalId))
				.orElseThrow(() -> new NotFound("Payout not found."));
		payouts.lockAccount(professionalId);
		Payout payout = payouts.lock(found.id()).orElseThrow(() -> new NotFound("Payout not found."));
		if (payout.status() == PayoutStatus.CANCELLED) {
			return PayoutView.of(payout);
		}
		if (payout.status() != PayoutStatus.REQUESTED && payout.status() != PayoutStatus.REVIEWED) {
			throw new RuleViolation("This payout can no longer be cancelled.");
		}
		Instant now = clock.instant();
		if (payouts.cancel(payout.id(), now)) {
			payouts.appendHistory(payout.id(), payout.status(), PayoutStatus.CANCELLED, "PROFESSIONAL", null, now);
			audit.record(AuditEntry.of("PAYOUT_CANCELLED", AuditOutcome.SUCCESS, actor.userId(), "payout", payout.id().toString(),
					Map.of()));
		}
		return PayoutView.of(payouts.find(payout.id()).orElseThrow());
	}

	// ---- staff ----

	@Transactional(value = "paymentsTx", readOnly = true)
	public ItemsView<AdminPayoutView> list(String status, int limit, int offset) {
		Actor actor = readAudited("payout-list");
		return new ItemsView<>(payouts.list(PayoutStatus.parse(status), limit, offset).stream()
				.map(p -> AdminPayoutView.of(p, actor.userId())).toList());
	}

	@Transactional(value = "paymentsTx", readOnly = true)
	public AdminPayoutView get(UUID id) {
		Actor actor = readAudited("payout");
		return payouts.find(id).map(p -> AdminPayoutView.of(p, actor.userId())).orElseThrow(() -> new NotFound("Payout not found."));
	}

	/**
	 * A support agent looks at a request and recommends it ({@code RECOMMEND}) or rejects it. Neither the professional nor
	 * anyone but staff may do this. The first review stands.
	 */
	@Transactional("paymentsTx")
	public AdminPayoutView review(UUID payoutId, String decision, String note) {
		Actor actor = CurrentActor.require();
		boolean recommend = "RECOMMEND".equals(decision);
		if (!recommend && !"REJECT".equals(decision)) {
			throw new RuleViolation("The decision must be RECOMMEND or REJECT.");
		}
		String text = cleanNote(note, !recommend, "A reason for rejecting is required.");
		Payout found = payouts.find(payoutId).orElseThrow(() -> new NotFound("Payout not found."));
		payouts.lockAccount(found.professionalId());
		Payout payout = payouts.lock(payoutId).orElseThrow(() -> new NotFound("Payout not found."));
		if (payout.status() != PayoutStatus.REQUESTED) {
			return AdminPayoutView.of(payout, actor.userId());
		}
		if (actor.userId().equals(payout.requestedBy())) {
			throw new Forbidden("Access is denied.");
		}
		Instant now = clock.instant();
		if (recommend) {
			payouts.review(payout.id(), actor.userId(), text, now);
			payouts.appendHistory(payout.id(), PayoutStatus.REQUESTED, PayoutStatus.REVIEWED, "STAFF", null, now);
			audit.record(AuditEntry.of("PAYOUT_REVIEWED", AuditOutcome.SUCCESS, actor.userId(), "payout", payout.id().toString(),
					Map.of()));
		}
		else {
			rejectNow(payout, "REVIEW", actor.userId(), text, now);
		}
		return AdminPayoutView.of(payouts.find(payout.id()).orElseThrow(), actor.userId());
	}

	/**
	 * A platform administrator approves or rejects a reviewed request. The reviewer and the professional cannot. Approval checks
	 * the balance again, then sends the payout to the provider in the same step. The first decision stands.
	 */
	@Transactional("paymentsTx")
	public AdminPayoutView decide(UUID payoutId, String decision, String note) {
		Actor actor = CurrentActor.require();
		boolean approve = "APPROVE".equals(decision);
		if (!approve && !"REJECT".equals(decision)) {
			throw new RuleViolation("The decision must be APPROVE or REJECT.");
		}
		String text = cleanNote(note, !approve, "A reason for rejecting is required.");
		Payout found = payouts.find(payoutId).orElseThrow(() -> new NotFound("Payout not found."));
		PayoutAccount account = payouts.lockAccount(found.professionalId()).orElseThrow(() -> new NotFound("Payout not found."));
		Payout payout = payouts.lock(payoutId).orElseThrow(() -> new NotFound("Payout not found."));
		if (payout.status() != PayoutStatus.REVIEWED) {
			return AdminPayoutView.of(payout, actor.userId());
		}
		if (actor.userId().equals(payout.reviewedBy()) || actor.userId().equals(payout.requestedBy())) {
			throw new Forbidden("Access is denied.");
		}
		Instant now = clock.instant();
		if (!approve) {
			rejectNow(payout, "DECISION", actor.userId(), text, now);
			return AdminPayoutView.of(payouts.find(payout.id()).orElseThrow(), actor.userId());
		}
		if (!properties.payouts().enabled()) {
			throw new RuleViolation("Payouts are not available right now.");
		}
		PaymentProvider provider = providers.primary()
				.orElseThrow(() -> new RuleViolation("Payments are not available right now."));
		if (!account.hasActive() || account.activeVersion() != payout.destinationVersion()) {
			throw new RuleViolation("The payout number changed after this was requested. Reject it and ask for a new payout.");
		}
		PayoutBalance balance = payouts.balance(payout.professionalId(), cutoff(now));
		// This payout is already counted in what was committed; it must still be covered by what has been earned.
		if (balance.seasoned() < balance.committed()) {
			throw new RuleViolation("The professional's balance no longer covers this payout. Reject it.");
		}
		payouts.approve(payout.id(), actor.userId(), text, now);
		payouts.appendHistory(payout.id(), PayoutStatus.REVIEWED, PayoutStatus.APPROVED, "STAFF", null, now);
		audit.record(AuditEntry.of("PAYOUT_APPROVED", AuditOutcome.SUCCESS, actor.userId(), "payout", payout.id().toString(),
				Map.of("amount", String.valueOf(payout.amount()))));
		String providerRef = provider.createPayout(payout.merchantPayoutReference(), accounts.reveal(account), payout.amount(),
				payout.currency());
		payouts.markSubmitted(payout.id(), provider.code(), providerRef, now);
		payouts.appendHistory(payout.id(), PayoutStatus.APPROVED, PayoutStatus.SUBMITTED, "STAFF", null, now);
		audit.record(AuditEntry.of("PAYOUT_SUBMITTED", AuditOutcome.SUCCESS, actor.userId(), "payout", payout.id().toString(),
				Map.of()));
		return AdminPayoutView.of(payouts.find(payout.id()).orElseThrow(), actor.userId());
	}

	// ---- the provider's callback ----

	/** A payout callback. A claim: it counts only after the provider confirms it when asked. */
	String onCallback(PaymentProvider provider, CallbackEvent event, Instant now) {
		var found = payouts.findByMerchantReference(event.merchantReference());
		if (found.isEmpty()) {
			audit.record(AuditEntry.of("PAYMENT_WEBHOOK_IGNORED", AuditOutcome.FAILURE, null, "payment-webhook", provider.code(),
					Map.of("reason", "unknown-payout")));
			return "IGNORED";
		}
		payouts.lockAccount(found.get().professionalId());
		Payout payout = payouts.lock(found.get().id()).orElse(null);
		if (payout == null) {
			return "IGNORED";
		}
		if (!provider.code().equals(payout.provider()) || event.amount() != payout.amount()
				|| !event.currency().equals(payout.currency())) {
			audit.record(AuditEntry.of("PAYMENT_WEBHOOK_REJECTED", AuditOutcome.DENIED, null, "payout", payout.id().toString(),
					Map.of("reason", "mismatch")));
			return "REJECTED";
		}
		if (payout.status() != PayoutStatus.SUBMITTED) {
			return "IGNORED";
		}
		ProviderStatus answer = provider.queryPayout(payout.providerPayoutReference());
		return switch (event.claimedStatus()) {
			case "SUCCEEDED" -> answer == ProviderStatus.SUCCEEDED ? succeed(payout, now) : notConfirmed(payout);
			case "FAILED" -> answer == ProviderStatus.FAILED ? fail(payout, now) : notConfirmed(payout);
			default -> "IGNORED";
		};
	}

	private String succeed(Payout payout, Instant now) {
		if (!payouts.finish(payout.id(), PayoutStatus.SUCCEEDED, now)) {
			return "IGNORED";
		}
		payouts.appendHistory(payout.id(), PayoutStatus.SUBMITTED, PayoutStatus.SUCCEEDED, "PROVIDER_CALLBACK", null, now);
		// The professional is owed that much less, and the gateway holds that much less of the platform's money.
		payments.postPayout(UUID.randomUUID(), payout.id(), List.of(
				new LedgerLine("PAYABLE_PROVIDER", payout.professionalId(), payout.amount(), 0),
				new LedgerLine("GATEWAY_RECEIVABLE", null, 0, payout.amount())), now);
		payouts.enqueueNotification(NotificationKind.PAYOUT_SUCCEEDED.name(), payout.requestedBy(), payout.id(), now);
		audit.record(AuditEntry.of("PAYOUT_SUCCEEDED", AuditOutcome.SUCCESS, null, "payout", payout.id().toString(),
				Map.of("amount", String.valueOf(payout.amount()))));
		return "PROCESSED";
	}

	private String fail(Payout payout, Instant now) {
		if (!payouts.finish(payout.id(), PayoutStatus.FAILED, now)) {
			return "IGNORED";
		}
		payouts.appendHistory(payout.id(), PayoutStatus.SUBMITTED, PayoutStatus.FAILED, "PROVIDER_CALLBACK", null, now);
		payouts.enqueueNotification(NotificationKind.PAYOUT_FAILED.name(), payout.requestedBy(), payout.id(), now);
		audit.record(AuditEntry.of("PAYOUT_FAILED", AuditOutcome.FAILURE, null, "payout", payout.id().toString(), Map.of()));
		return "PROCESSED";
	}

	private String notConfirmed(Payout payout) {
		audit.record(AuditEntry.of("PAYMENT_NOT_CONFIRMED", AuditOutcome.FAILURE, null, "payout", payout.id().toString(), Map.of()));
		return "IGNORED";
	}

	// ---- helpers ----

	private void rejectNow(Payout payout, String stage, UUID by, String note, Instant now) {
		if (payouts.reject(payout.id(), stage, by, note, now)) {
			payouts.appendHistory(payout.id(), payout.status(), PayoutStatus.REJECTED, "STAFF", stage, now);
			payouts.enqueueNotification(NotificationKind.PAYOUT_REJECTED.name(), payout.requestedBy(), payout.id(), now);
			audit.record(AuditEntry.of("PAYOUT_REJECTED", AuditOutcome.SUCCESS, by, "payout", payout.id().toString(), Map.of()));
		}
	}

	private Actor readAudited(String what) {
		Actor actor = CurrentActor.require();
		audit.record(AuditEntry.of("PAYMENT_OPS_READ", AuditOutcome.SUCCESS, actor.userId(), "payment-ops", what, Map.of()));
		return actor;
	}

	private Instant cutoff(Instant now) {
		return now.minus(Duration.ofDays(properties.payouts().holdDays()));
	}

	private static String newMerchantReference() {
		return "AFP" + UUID.randomUUID().toString().replace("-", "").toUpperCase();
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
