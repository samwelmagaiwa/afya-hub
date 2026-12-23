package tz.healthcare.modules.payment.application.dto;

import java.time.Instant;
import java.time.LocalDate;
import java.util.List;
import java.util.UUID;

import tz.healthcare.modules.payment.domain.model.Dispute;
import tz.healthcare.modules.payment.domain.model.PaymentIntent;
import tz.healthcare.modules.payment.domain.model.PaymentSummary;
import tz.healthcare.modules.payment.domain.model.ReconciliationException;
import tz.healthcare.modules.payment.domain.model.Refund;
import tz.healthcare.modules.payment.domain.repository.StatementRepository.StatementSummary;

/** What the API returns: allow-lists, never entities. No payer id, patient id or internal key leaves the module. */
public final class PaymentDtos {

	private PaymentDtos() {
	}

	/** A page of results. */
	public record ItemsView<T>(List<T> items) {
	}

	/** The breakdown on the invoice; the total is always the sum of the lines. */
	public record AmountsView(long serviceAmount, long travelAmount, long consumablesAmount, long platformFeeAmount,
			long taxAmount, long totalAmount, String currency) {

		static AmountsView of(PaymentIntent i) {
			return new AmountsView(i.serviceAmount(), i.travelAmount(), i.consumablesAmount(), i.platformFeeAmount(),
					i.taxAmount(), i.totalAmount(), i.currency());
		}
	}

	/** A refund as the patient sees it: how much, why, and how far it got. */
	public record PatientRefundView(UUID id, long amount, String reason, String status, Instant createdAt, Instant settledAt) {

		static PatientRefundView of(Refund r) {
			return new PatientRefundView(r.id(), r.amount(), r.reason().name(), r.status().name(), r.createdAt(), r.settledAt());
		}
	}

	/**
	 * A payment intent and its invoice record (not a tax invoice). {@code paymentReference} is the provider's reference
	 * for the charge. {@code followUp} is {@code REFUND_REQUIRED} while money that arrived for an appointment that can no
	 * longer use it has not gone back. {@code refundState} is {@code NONE}, {@code PARTIAL} or {@code FULL}.
	 */
	public record PaymentView(UUID id, UUID appointmentId, String status, String invoiceNumber, AmountsView amounts,
			String provider, String paymentReference, Instant expiresAt, Instant createdAt, Instant settledAt,
			String followUp, long refundedAmount, String refundState, boolean disputed, List<PatientRefundView> refunds) {

		public static PaymentView of(PaymentIntent i, PaymentSummary summary, List<Refund> refunds) {
			return new PaymentView(i.id(), i.appointmentId(), i.status().name(), i.invoiceNumber(), AmountsView.of(i),
					i.provider(), i.providerReference(), i.expiresAt(), i.createdAt(), i.settledAt(), i.followUp(),
					summary.refunded(), summary.refundState(i.totalAmount()), summary.disputeOpen(),
					refunds.stream().map(PatientRefundView::of).toList());
		}
	}

	// ---- staff views: ids, amounts and states only. No payer, patient or provider identity ----

	public record AdminPaymentView(UUID id, UUID appointmentId, String status, String followUp, String invoiceNumber,
			String provider, AmountsView amounts, long refundedAmount, long refundableAmount, String refundState,
			boolean disputed, boolean reconciled, Instant createdAt, Instant settledAt) {

		public static AdminPaymentView of(PaymentIntent i, PaymentSummary s) {
			boolean succeeded = i.status() == tz.healthcare.modules.payment.domain.enums.PaymentStatus.SUCCEEDED;
			return new AdminPaymentView(i.id(), i.appointmentId(), i.status().name(), i.followUp(), i.invoiceNumber(),
					i.provider(), AmountsView.of(i), s.refunded(), succeeded ? s.refundable(i.totalAmount()) : 0,
					s.refundState(i.totalAmount()), s.disputeOpen(), s.statementMatchedAt() != null, i.createdAt(), i.settledAt());
		}
	}

	public record RefundView(UUID id, UUID paymentId, long amount, String currency, String reason, String source,
			String status, String note, String decisionNote, boolean requestedByMe, Instant createdAt, Instant decidedAt,
			Instant settledAt) {

		public static RefundView of(Refund r, UUID viewer) {
			return new RefundView(r.id(), r.intentId(), r.amount(), r.currency(), r.reason().name(),
					r.automatic() ? "AUTOMATIC" : "MANUAL", r.status().name(), r.note(), r.decisionNote(),
					r.requestedBy() != null && r.requestedBy().equals(viewer), r.createdAt(), r.decidedAt(), r.settledAt());
		}
	}

	public record DisputeView(UUID id, UUID paymentId, long amount, String currency, String status, Instant openedAt,
			Instant closedAt) {

		public static DisputeView of(Dispute d) {
			return new DisputeView(d.id(), d.intentId(), d.amount(), d.currency(), d.status().name(), d.openedAt(), d.closedAt());
		}
	}

	public record AdminPaymentDetail(AdminPaymentView payment, List<RefundView> refunds, List<DisputeView> disputes) {
	}

	public record ExceptionView(UUID id, String provider, LocalDate statementDate, String kind, String itemKind,
			String providerReference, UUID paymentId, Long expectedAmount, Long actualAmount, String status,
			String resolutionNote, Instant createdAt, Instant resolvedAt) {

		public static ExceptionView of(ReconciliationException e) {
			return new ExceptionView(e.id(), e.provider(), e.statementDate(), e.kind(), e.itemKind(), e.providerReference(),
					e.intentId(), e.expectedAmount(), e.actualAmount(), e.status(), e.resolutionNote(), e.createdAt(),
					e.resolvedAt());
		}
	}

	public record StatementView(LocalDate statementDate, String provider, int lineCount, Instant fetchedAt,
			long openExceptions) {

		public static StatementView of(StatementSummary s) {
			return new StatementView(s.statementDate(), s.provider(), s.lineCount(), s.fetchedAt(), s.openExceptions());
		}
	}

	// ---- payouts (docs/security/PHASE5C_THREAT_MODEL.md) ----

	/** The destination as its owner sees it: masked numbers only, and a change that is waiting. */
	public record PayoutAccountView(String activeNumber, Instant activeSince, String pendingNumber, Instant pendingEffectiveAt) {

		public static PayoutAccountView of(tz.healthcare.modules.payment.domain.model.PayoutAccount a) {
			return new PayoutAccountView(a == null ? null : a.activeMask(), a == null ? null : a.activeSince(),
					a == null ? null : a.pendingMask(), a == null ? null : a.pendingEffectiveAt());
		}
	}

	/** What a professional may withdraw. {@code availableAmount} is never below zero; {@code shortfallAmount} is how far refunds after a payout pushed them below it. */
	public record PayoutBalanceView(long availableAmount, long inHoldAmount, long notCompletedAmount, long disputedAmount,
			long committedAmount, long shortfallAmount, long minimumAmount, long maximumAmount, int holdDays,
			boolean destinationReady, boolean payoutOpen, String currency) {
	}

	/** A payout as the professional sees it. */
	public record PayoutView(UUID id, long amount, String currency, String status, String destination, Instant createdAt,
			Instant settledAt) {

		public static PayoutView of(tz.healthcare.modules.payment.domain.model.Payout p) {
			return new PayoutView(p.id(), p.amount(), p.currency(), p.status().name(), p.destinationMask(), p.createdAt(),
					p.settledAt());
		}
	}

	/** A payout for staff: ids, amounts, masked destination and notes. {@code reviewedByMe} tells a reviewer they cannot approve it. */
	public record AdminPayoutView(UUID id, UUID professionalId, long amount, String currency, String status, String destination,
			String reviewNote, String decisionNote, boolean reviewedByMe, Instant createdAt, Instant reviewedAt,
			Instant decidedAt, Instant settledAt) {

		public static AdminPayoutView of(tz.healthcare.modules.payment.domain.model.Payout p, UUID viewer) {
			return new AdminPayoutView(p.id(), p.professionalId(), p.amount(), p.currency(), p.status().name(),
					p.destinationMask(), p.reviewNote(), p.decisionNote(), p.reviewedBy() != null && p.reviewedBy().equals(viewer),
					p.createdAt(), p.reviewedAt(), p.decidedAt(), p.settledAt());
		}
	}
}
