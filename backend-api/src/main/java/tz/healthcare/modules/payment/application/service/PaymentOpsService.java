package tz.healthcare.modules.payment.application.service;

import java.time.Clock;
import java.util.List;
import java.util.Map;
import java.util.UUID;

import org.springframework.stereotype.Service;
import org.springframework.transaction.annotation.Transactional;

import tz.healthcare.modules.payment.application.dto.PaymentDtos.AdminPaymentDetail;
import tz.healthcare.modules.payment.application.dto.PaymentDtos.AdminPaymentView;
import tz.healthcare.modules.payment.application.dto.PaymentDtos.DisputeView;
import tz.healthcare.modules.payment.application.dto.PaymentDtos.ExceptionView;
import tz.healthcare.modules.payment.application.dto.PaymentDtos.ItemsView;
import tz.healthcare.modules.payment.application.dto.PaymentDtos.RefundView;
import tz.healthcare.modules.payment.application.dto.PaymentDtos.StatementView;
import tz.healthcare.modules.payment.domain.enums.DisputeStatus;
import tz.healthcare.modules.payment.domain.enums.PaymentStatus;
import tz.healthcare.modules.payment.domain.enums.RefundStatus;
import tz.healthcare.modules.payment.domain.repository.PaymentRepository;
import tz.healthcare.modules.payment.domain.repository.RefundRepository;
import tz.healthcare.modules.payment.domain.repository.StatementRepository;
import tz.healthcare.shared.audit.AuditEntry;
import tz.healthcare.shared.audit.AuditOutcome;
import tz.healthcare.shared.audit.AuditRecorder;
import tz.healthcare.shared.error.DomainExceptions.NotFound;
import tz.healthcare.shared.error.DomainExceptions.RuleViolation;
import tz.healthcare.shared.security.Actor;
import tz.healthcare.shared.security.CurrentActor;
import tz.healthcare.shared.validation.PlainText;

/**
 * What staff see of payments: ids, amounts and states, never who paid. Every read is audited, lists are capped, and the
 * only write here is resolving a reconciliation exception with a note (threat model B9).
 */
@Service
public class PaymentOpsService {

	private final PaymentRepository payments;
	private final RefundRepository refunds;
	private final StatementRepository statements;
	private final AuditRecorder audit;
	private final Clock clock = Clock.systemUTC();

	PaymentOpsService(PaymentRepository payments, RefundRepository refunds, StatementRepository statements,
			AuditRecorder audit) {
		this.payments = payments;
		this.refunds = refunds;
		this.statements = statements;
		this.audit = audit;
	}

	@Transactional(value = "paymentsTx", readOnly = true)
	public ItemsView<AdminPaymentView> payments(String status, String followUp, int limit, int offset) {
		if (followUp != null && !"REFUND_REQUIRED".equals(followUp)) {
			throw new RuleViolation("Unknown follow-up filter.");
		}
		Actor actor = read("payment-list");
		return new ItemsView<>(payments.search(PaymentStatus.parse(status), followUp, limit, offset).stream()
				.map(i -> AdminPaymentView.of(i, refunds.summary(i.id()))).toList());
	}

	@Transactional(value = "paymentsTx", readOnly = true)
	public AdminPaymentDetail payment(UUID id) {
		Actor actor = read("payment");
		var intent = payments.find(id).orElseThrow(() -> new NotFound("Payment not found."));
		return new AdminPaymentDetail(AdminPaymentView.of(intent, refunds.summary(id)),
				refunds.findByIntent(id).stream().map(r -> RefundView.of(r, actor.userId())).toList(),
				refunds.findDisputesByIntent(id).stream().map(DisputeView::of).toList());
	}

	@Transactional(value = "paymentsTx", readOnly = true)
	public ItemsView<RefundView> refunds(String status, int limit, int offset) {
		Actor actor = read("refund-list");
		return new ItemsView<>(refunds.list(RefundStatus.parse(status), limit, offset).stream().map(r -> RefundView.of(r, actor.userId())).toList());
	}

	@Transactional(value = "paymentsTx", readOnly = true)
	public RefundView refund(UUID id) {
		Actor actor = read("refund");
		return refunds.find(id).map(r -> RefundView.of(r, actor.userId())).orElseThrow(() -> new NotFound("Refund not found."));
	}

	@Transactional(value = "paymentsTx", readOnly = true)
	public ItemsView<DisputeView> disputes(String status, int limit, int offset) {
		read("dispute-list");
		return new ItemsView<>(refunds.listDisputes(DisputeStatus.parse(status), limit, offset).stream().map(DisputeView::of).toList());
	}

	@Transactional(value = "paymentsTx", readOnly = true)
	public ItemsView<ExceptionView> exceptions(String status, int limit, int offset) {
		if (status != null && !List.of("OPEN", "RESOLVED").contains(status)) {
			throw new RuleViolation("Unknown status filter.");
		}
		read("exception-list");
		return new ItemsView<>(statements.listExceptions(status, limit, offset).stream().map(ExceptionView::of).toList());
	}

	@Transactional(value = "paymentsTx", readOnly = true)
	public ItemsView<StatementView> statements(int limit) {
		read("statement-list");
		return new ItemsView<>(statements.recentStatements(limit).stream().map(StatementView::of).toList());
	}

	/** Closes an exception after a person looked at it. Idempotent: the first resolution stands. */
	@Transactional("paymentsTx")
	public ExceptionView resolve(UUID id, String note) {
		Actor actor = CurrentActor.require();
		String text = note == null ? "" : note.strip();
		if (text.isEmpty() || text.length() > 200) {
			throw new RuleViolation("A note of up to 200 characters is required.");
		}
		PlainText.check(text);
		var found = statements.findException(id).orElseThrow(() -> new NotFound("Exception not found."));
		if (statements.resolve(id, actor.userId(), text, clock.instant())) {
			audit.record(AuditEntry.of("PAYMENT_EXCEPTION_RESOLVED", AuditOutcome.SUCCESS, actor.userId(), "exception",
					id.toString(), Map.of("kind", found.kind())));
		}
		return ExceptionView.of(statements.findException(id).orElseThrow());
	}

	private Actor read(String what) {
		Actor actor = CurrentActor.require();
		audit.record(AuditEntry.of("PAYMENT_OPS_READ", AuditOutcome.SUCCESS, actor.userId(), "payment-ops", what, Map.of()));
		return actor;
	}
}
