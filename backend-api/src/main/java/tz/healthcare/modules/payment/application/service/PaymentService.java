package tz.healthcare.modules.payment.application.service;

import java.time.Clock;
import java.time.Duration;
import java.time.Instant;
import java.util.Map;
import java.util.UUID;

import org.springframework.boot.context.properties.EnableConfigurationProperties;
import org.springframework.stereotype.Service;
import org.springframework.transaction.annotation.Transactional;

import tz.healthcare.modules.payment.application.dto.PaymentDtos.PaymentView;
import tz.healthcare.modules.payment.domain.enums.PaymentStatus;
import tz.healthcare.modules.payment.domain.model.PaymentIntent;
import tz.healthcare.modules.payment.domain.repository.PaymentRepository;
import tz.healthcare.modules.payment.domain.repository.RefundRepository;
import tz.healthcare.shared.audit.AuditEntry;
import tz.healthcare.shared.audit.AuditOutcome;
import tz.healthcare.shared.audit.AuditRecorder;
import tz.healthcare.shared.crypto.FieldCipher;
import tz.healthcare.shared.error.DomainExceptions.Forbidden;
import tz.healthcare.shared.error.DomainExceptions.NotFound;
import tz.healthcare.shared.error.DomainExceptions.RuleViolation;
import tz.healthcare.shared.idempotency.IdempotencyKey;
import tz.healthcare.shared.ports.AppointmentPayments;
import tz.healthcare.shared.ports.PatientDirectory;
import tz.healthcare.shared.security.Actor;
import tz.healthcare.shared.security.CurrentActor;

/**
 * Creating and reading payment intents. The amount always comes from the appointment's stored price, never from the
 * request; only the account that booked may pay; one live intent per appointment. Threat model:
 * docs/security/PHASE5A_THREAT_MODEL.md D4, D10.
 */
@Service
@EnableConfigurationProperties(PaymentProperties.class)
public class PaymentService {

	private static final String CURRENCY = "TZS";

	private final PaymentRepository repository;
	private final RefundRepository refunds;
	private final AppointmentPayments appointments;
	private final PatientDirectory patients;
	private final PaymentProviders providers;
	private final PaymentProperties properties;
	private final AuditRecorder audit;
	private final FieldCipher cipher;
	private final Clock clock = Clock.systemUTC();

	PaymentService(PaymentRepository repository, RefundRepository refunds, AppointmentPayments appointments, PatientDirectory patients,
			PaymentProviders providers, PaymentProperties properties, AuditRecorder audit, FieldCipher cipher) {
		this.repository = repository;
		this.refunds = refunds;
		this.appointments = appointments;
		this.patients = patients;
		this.providers = providers;
		this.properties = properties;
		this.audit = audit;
		this.cipher = cipher;
	}

	/**
	 * Opens a payment for an appointment that is waiting for it. The key is required: a retry returns the first intent
	 * and never a second charge. Asking again while an intent is live returns that one.
	 */
	@Transactional("paymentsTx")
	public PaymentView create(UUID appointmentId, String idempotencyKey) {
		Actor actor = CurrentActor.require();
		String key = IdempotencyKey.validate(idempotencyKey);
		if (key == null) {
			throw new RuleViolation("An Idempotency-Key header is required.");
		}
		if (appointmentId == null) {
			throw new RuleViolation("The appointment is required.");
		}
		var patient = patients.findByUser(actor.userId()).orElseThrow(() -> new Forbidden("Access is denied."));
		String requestHash = cipher.blindIndex("payment.intent|" + appointmentId);
		var prior = repository.findIdempotent(actor.userId(), key);
		if (prior.isPresent()) {
			IdempotencyKey.requireSameRequest(prior.get(), requestHash);
			return repository.find(prior.get().resourceId()).filter(i -> i.payerUserId().equals(actor.userId()))
					.map(this::view).orElseThrow(() -> new NotFound("Payment not found."));
		}
		// Ownership first, so a stranger cannot make the server take locks on other people's appointments.
		appointments.findPayable(appointmentId).filter(p -> p.patientId().equals(patient.patientId()))
				.orElseThrow(() -> new NotFound("Appointment not found."));
		repository.lockAppointment(appointmentId);
		var payable = appointments.findPayable(appointmentId).filter(p -> p.patientId().equals(patient.patientId()))
				.orElseThrow(() -> new NotFound("Appointment not found."));
		Instant now = clock.instant();
		var live = repository.findLiveByAppointment(appointmentId);
		if (live.isPresent()) {
			repository.storeIdempotent(actor.userId(), key, requestHash, live.get().id(), now);
			return view(live.get());
		}
		if (!"AWAITING_PAYMENT".equals(payable.status()) || payable.paymentDueAt() == null
				|| !payable.paymentDueAt().isAfter(now) || payable.totalAmount() <= 0) {
			throw new RuleViolation("This appointment is not waiting for payment.");
		}
		var provider = providers.primary().orElseThrow(() -> new RuleViolation("Payments are not available right now."));

		UUID id = UUID.randomUUID();
		Instant expires = now.plus(Duration.ofMinutes(properties.intentMinutes()));
		expires = expires.isAfter(payable.paymentDueAt()) ? payable.paymentDueAt() : expires;
		String merchantReference = "AFY" + id.toString().replace("-", "").toUpperCase();
		PaymentIntent intent = new PaymentIntent(id, appointmentId, actor.userId(), patient.patientId(),
				payable.professionalId(), provider.code(), merchantReference, null, repository.nextInvoiceNumber(),
				payable.serviceAmount(), payable.travelAmount(), payable.consumablesAmount(), 0, 0, payable.totalAmount(),
				CURRENCY, PaymentStatus.INITIATED, null, now, now, expires, null);
		repository.insert(intent);
		repository.appendHistory(id, null, PaymentStatus.INITIATED, "PAYER", null, now);
		String providerReference = provider.createCharge(merchantReference, intent.totalAmount(), CURRENCY);
		repository.markPending(id, providerReference, now);
		repository.appendHistory(id, PaymentStatus.INITIATED, PaymentStatus.PENDING, "PAYER", null, now);
		repository.storeIdempotent(actor.userId(), key, requestHash, id, now);
		audit.record(AuditEntry.of("PAYMENT_INTENT_CREATED", AuditOutcome.SUCCESS, actor.userId(), "payment", id.toString(),
				Map.of("total", String.valueOf(intent.totalAmount()), "provider", provider.code())));
		return view(repository.find(id).orElseThrow(() -> new NotFound("Payment not found.")));
	}

	private PaymentView view(PaymentIntent intent) {
		return PaymentView.of(intent, refunds.summary(intent.id()), refunds.findByIntent(intent.id()));
	}

	/** Only the account that opened the payment may read it; anyone else is told it does not exist. */
	@Transactional(value = "paymentsTx", readOnly = true)
	public PaymentView get(UUID id) {
		Actor actor = CurrentActor.require();
		return repository.find(id).filter(i -> i.payerUserId().equals(actor.userId())).map(this::view)
				.orElseThrow(() -> new NotFound("Payment not found."));
	}
}
