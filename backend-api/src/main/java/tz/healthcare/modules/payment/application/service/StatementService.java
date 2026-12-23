package tz.healthcare.modules.payment.application.service;

import java.time.Clock;
import java.time.Instant;
import java.time.LocalDate;
import java.time.ZoneOffset;
import java.util.List;
import java.util.Map;
import java.util.Set;
import java.util.stream.Collectors;
import java.util.UUID;

import org.slf4j.Logger;
import org.slf4j.LoggerFactory;
import org.springframework.stereotype.Service;
import org.springframework.transaction.annotation.Transactional;

import tz.healthcare.modules.payment.application.port.PaymentProvider;
import tz.healthcare.modules.payment.domain.enums.DisputeStatus;
import tz.healthcare.modules.payment.domain.enums.PaymentStatus;
import tz.healthcare.modules.payment.domain.enums.PayoutStatus;
import tz.healthcare.modules.payment.domain.enums.RefundStatus;
import tz.healthcare.modules.payment.domain.model.ReconciliationException;
import tz.healthcare.modules.payment.domain.model.StatementLine;
import tz.healthcare.modules.payment.domain.repository.PaymentRepository;
import tz.healthcare.modules.payment.domain.repository.PayoutRepository;
import tz.healthcare.modules.payment.domain.repository.RefundRepository;
import tz.healthcare.modules.payment.domain.repository.StatementRepository;
import tz.healthcare.shared.audit.AuditEntry;
import tz.healthcare.shared.audit.AuditOutcome;
import tz.healthcare.shared.audit.AuditRecorder;

/**
 * Matching the provider's daily statement with the platform's books (threat model B8). A line that agrees marks the
 * payment, refund or dispute as reconciled; a difference raises one exception for a person. Nothing here moves money, and
 * running a day twice changes nothing.
 */
@Service
public class StatementService {

	private static final Logger log = LoggerFactory.getLogger(StatementService.class);
	private static final int BATCH = 500;

	private final PaymentProviders providers;
	private final PaymentRepository payments;
	private final RefundRepository refunds;
	private final StatementRepository statements;
	private final PayoutRepository payoutRepository;
	private final PaymentProperties properties;
	private final AuditRecorder audit;
	private final StatementService self;
	private final Clock clock = Clock.systemUTC();

	StatementService(PaymentProviders providers, PaymentRepository payments, RefundRepository refunds,
			StatementRepository statements, PayoutRepository payoutRepository, PaymentProperties properties, AuditRecorder audit,
			@org.springframework.context.annotation.Lazy StatementService self) {
		this.providers = providers;
		this.payments = payments;
		this.refunds = refunds;
		this.statements = statements;
		this.payoutRepository = payoutRepository;
		this.properties = properties;
		this.audit = audit;
		this.self = self;
	}

	/**
	 * Pulls every statement day that is missing up to yesterday (UTC), at most the configured number of days back. Each day
	 * is its own transaction and a failing provider is skipped, so a day that cannot be fetched is tried again next time.
	 */
	public int catchUp() {
		LocalDate yesterday = LocalDate.now(clock).minusDays(1);
		int processed = 0;
		for (PaymentProvider provider : providers.all()) {
			LocalDate first = statements.lastDay(provider.code()).map(d -> d.plusDays(1)).orElse(yesterday);
			LocalDate earliest = yesterday.minusDays(properties.statementCatchUpDays() - 1L);
			for (LocalDate day = first.isBefore(earliest) ? earliest : first; !day.isAfter(yesterday); day = day.plusDays(1)) {
				try {
					processed += self.processDay(provider.code(), day) ? 1 : 0;
				}
				catch (RuntimeException ex) {
					log.warn("Statement for a provider day could not be processed: {}", ex.getClass().getSimpleName());
					break;
				}
			}
		}
		return processed;
	}

	/** False if that provider is not switched on or the day was already processed. */
	@Transactional("paymentsTx")
	public boolean processDay(String providerCode, LocalDate day) {
		PaymentProvider provider = providers.find(providerCode).orElse(null);
		if (provider == null || statements.exists(provider.code(), day)) {
			return false;
		}
		Instant now = clock.instant();
		List<StatementLine> lines = provider.fetchStatement(day);
		if (!statements.store(UUID.randomUUID(), provider.code(), day, lines, now)) {
			return false;
		}
		int raised = 0;
		for (StatementLine line : lines) {
			raised += match(provider, day, line, now) ? 1 : 0;
		}
		Instant startOfDay = day.atStartOfDay(ZoneOffset.UTC).toInstant();
		// What is on the statement but disagreed was already raised above; it is not also "missing".
		Set<String> onStatement = lines.stream().map(StatementLine::providerReference).collect(Collectors.toSet());
		for (var i : statements.unmatchedIntents(provider.code(), startOfDay, BATCH)) {
			if (onStatement.contains(i.providerReference())) {
				continue;
			}
			raised += raise(provider, day, "MISSING_AT_PROVIDER", "CHARGE", i.providerReference(), i.id(), i.totalAmount(), null, now) ? 1 : 0;
		}
		for (var r : statements.unmatchedRefunds(provider.code(), startOfDay, BATCH)) {
			if (onStatement.contains(r.providerRefundReference())) {
				continue;
			}
			raised += raise(provider, day, "MISSING_AT_PROVIDER", "REFUND", r.providerRefundReference(), r.intentId(), r.amount(), null, now) ? 1 : 0;
		}
		for (var d : statements.unmatchedDisputes(provider.code(), startOfDay, BATCH)) {
			if (onStatement.contains(d.providerDisputeId())) {
				continue;
			}
			raised += raise(provider, day, "MISSING_AT_PROVIDER", "CHARGEBACK", d.providerDisputeId(), d.intentId(), d.amount(), null, now) ? 1 : 0;
		}
		for (var o : payoutRepository.unmatchedPayouts(provider.code(), startOfDay, BATCH)) {
			if (onStatement.contains(o.providerPayoutReference())) {
				continue;
			}
			raised += raise(provider, day, "MISSING_AT_PROVIDER", "PAYOUT", o.providerPayoutReference(), null, o.amount(), null, now) ? 1 : 0;
		}
		audit.record(AuditEntry.of("PAYMENT_STATEMENT_PROCESSED", AuditOutcome.SUCCESS, null, "statement", provider.code() + ":" + day,
				Map.of("lines", String.valueOf(lines.size()), "exceptions", String.valueOf(raised))));
		return true;
	}

	/** True if the line raised a new exception. */
	private boolean match(PaymentProvider provider, LocalDate day, StatementLine line, Instant now) {
		String code = provider.code();
		return switch (line.kind()) {
			case "CHARGE" -> {
				var intent = payments.findByProviderReference(code, line.providerReference()).orElse(null);
				if (intent == null) {
					yield raise(provider, day, "UNKNOWN_AT_PLATFORM", "CHARGE", line.providerReference(), null, null, line.amount(), now);
				}
				if (intent.status() != PaymentStatus.SUCCEEDED) {
					yield raise(provider, day, "STATE_MISMATCH", "CHARGE", line.providerReference(), intent.id(), intent.totalAmount(), line.amount(), now);
				}
				if (intent.totalAmount() != line.amount() || !intent.currency().equals(line.currency())) {
					yield raise(provider, day, "AMOUNT_MISMATCH", "CHARGE", line.providerReference(), intent.id(), intent.totalAmount(), line.amount(), now);
				}
				statements.markIntentMatched(intent.id(), now);
				yield false;
			}
			case "REFUND" -> {
				var refund = refunds.findByProviderRefundReference(line.providerReference()).orElse(null);
				if (refund == null) {
					yield raise(provider, day, "UNKNOWN_AT_PLATFORM", "REFUND", line.providerReference(), null, null, line.amount(), now);
				}
				if (refund.status() != RefundStatus.SUCCEEDED) {
					yield raise(provider, day, "STATE_MISMATCH", "REFUND", line.providerReference(), refund.intentId(), refund.amount(), line.amount(), now);
				}
				if (refund.amount() != line.amount() || !refund.currency().equals(line.currency())) {
					yield raise(provider, day, "AMOUNT_MISMATCH", "REFUND", line.providerReference(), refund.intentId(), refund.amount(), line.amount(), now);
				}
				statements.markRefundMatched(refund.id(), now);
				yield false;
			}
			case "PAYOUT" -> {
				var payout = payoutRepository.findByProviderReference(code, line.providerReference()).orElse(null);
				if (payout == null) {
					yield raise(provider, day, "UNKNOWN_AT_PLATFORM", "PAYOUT", line.providerReference(), null, null, line.amount(), now);
				}
				if (payout.status() != PayoutStatus.SUCCEEDED) {
					yield raise(provider, day, "STATE_MISMATCH", "PAYOUT", line.providerReference(), null, payout.amount(), line.amount(), now);
				}
				if (payout.amount() != line.amount() || !payout.currency().equals(line.currency())) {
					yield raise(provider, day, "AMOUNT_MISMATCH", "PAYOUT", line.providerReference(), null, payout.amount(), line.amount(), now);
				}
				payoutRepository.markPayoutMatched(payout.id(), now);
				yield false;
			}
			case "CHARGEBACK" -> {
				var dispute = refunds.findDispute(code, line.providerReference()).orElse(null);
				if (dispute == null) {
					yield raise(provider, day, "UNKNOWN_AT_PLATFORM", "CHARGEBACK", line.providerReference(), null, null, line.amount(), now);
				}
				if (dispute.status() != DisputeStatus.LOST) {
					yield raise(provider, day, "STATE_MISMATCH", "CHARGEBACK", line.providerReference(), dispute.intentId(), dispute.amount(), line.amount(), now);
				}
				if (dispute.amount() != line.amount() || !dispute.currency().equals(line.currency())) {
					yield raise(provider, day, "AMOUNT_MISMATCH", "CHARGEBACK", line.providerReference(), dispute.intentId(), dispute.amount(), line.amount(), now);
				}
				statements.markDisputeMatched(dispute.id(), now);
				yield false;
			}
			default -> false;
		};
	}

	private boolean raise(PaymentProvider provider, LocalDate day, String kind, String itemKind, String reference, UUID intentId,
			Long expected, Long actual, Instant now) {
		boolean isNew = statements.raise(new ReconciliationException(UUID.randomUUID(), provider.code(), day, kind, itemKind,
				reference, intentId, expected, actual, "OPEN", null, now, null));
		if (isNew) {
			audit.record(AuditEntry.of("PAYMENT_EXCEPTION_RAISED", AuditOutcome.FAILURE, null, "statement",
					provider.code() + ":" + day, Map.of("kind", kind, "item", itemKind)));
		}
		return isNew;
	}
}
