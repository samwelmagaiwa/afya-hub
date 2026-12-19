package tz.healthcare.modules.payment.application.service;

import java.time.Clock;
import java.time.Duration;
import java.time.Instant;
import java.util.List;
import java.util.Map;
import java.util.UUID;
import java.util.regex.Pattern;

import org.springframework.stereotype.Service;
import org.springframework.transaction.annotation.Transactional;

import tz.healthcare.modules.payment.application.dto.PaymentDtos.PayoutAccountView;
import tz.healthcare.modules.payment.domain.model.PayoutAccount;
import tz.healthcare.modules.payment.domain.repository.PayoutRepository;
import tz.healthcare.shared.audit.AuditEntry;
import tz.healthcare.shared.audit.AuditOutcome;
import tz.healthcare.shared.audit.AuditRecorder;
import tz.healthcare.shared.crypto.FieldCipher;
import tz.healthcare.shared.error.DomainExceptions.Forbidden;
import tz.healthcare.shared.error.DomainExceptions.RuleViolation;
import tz.healthcare.shared.model.NotificationKind;
import tz.healthcare.shared.ports.ProfessionalCatalogue;
import tz.healthcare.shared.ports.ProfessionalDirectory;
import tz.healthcare.shared.security.AccessMatrix;
import tz.healthcare.shared.security.Actor;
import tz.healthcare.shared.security.CurrentActor;
import tz.healthcare.shared.security.Permission;

/**
 * A professional's payout destination (threat model C4). A new number is stored encrypted, shown masked, and used only after
 * a delay that the owner can watch and cancel; every step tells the owner. The number never reaches a log, an audit row or an
 * error. While a payout is open no change is applied, so a payout is never redirected mid-flight.
 */
@Service
public class PayoutAccountService {

	private static final Pattern NUMBER = Pattern.compile("^255[67][0-9]{8}$");
	private static final Pattern SEPARATORS = Pattern.compile("[ \\-]");
	private static final int BATCH = 100;

	private final PayoutRepository payouts;
	private final ProfessionalDirectory professionals;
	private final ProfessionalCatalogue catalogue;
	private final PaymentProperties properties;
	private final FieldCipher cipher;
	private final AuditRecorder audit;
	private final Clock clock = Clock.systemUTC();

	PayoutAccountService(PayoutRepository payouts, ProfessionalDirectory professionals, ProfessionalCatalogue catalogue,
			PaymentProperties properties, FieldCipher cipher, AuditRecorder audit) {
		this.payouts = payouts;
		this.catalogue = catalogue;
		this.professionals = professionals;
		this.properties = properties;
		this.cipher = cipher;
		this.audit = audit;
	}

	/** The caller's destination, with a due change applied first. */
	@Transactional("paymentsTx")
	public PayoutAccountView get() {
		UUID professionalId = ownProfessional(CurrentActor.require());
		applyDue(professionalId, clock.instant());
		return PayoutAccountView.of(payouts.findAccount(professionalId).orElse(null));
	}

	/** Sets a new number. It becomes active after the delay. Replacing a waiting change restarts the wait. */
	@Transactional("paymentsTx")
	public PayoutAccountView set(String input) {
		Actor actor = CurrentActor.require();
		UUID professionalId = currentProfessional(actor, Permission.PAYOUT_MANAGE_OWN);
		if (!properties.payouts().enabled()) {
			throw new RuleViolation("Payouts are not available right now.");
		}
		String number = normalise(input);
		Instant now = clock.instant();
		payouts.createAccountIfAbsent(professionalId, actor.userId(), now);
		PayoutAccount account = payouts.lockAccount(professionalId).orElseThrow();
		String blind = cipher.blindIndex("payout-number|" + number);
		if (blind.equals(account.activeBlind())) {
			throw new RuleViolation("That number is already your payout number.");
		}
		if (payouts.numberTaken(blind, professionalId)) {
			// Same answer whoever has it, so this cannot be used to find out whose number it is.
			throw new RuleViolation("That number cannot be used.");
		}
		Instant effective = now.plus(Duration.ofHours(properties.payouts().changeHours()));
		payouts.setPending(professionalId, cipher.encrypt(number, "payout-account|" + professionalId), mask(number), blind,
				effective, now);
		payouts.enqueueNotification(NotificationKind.PAYOUT_ACCOUNT_CHANGE_PENDING.name(), account.userId(), professionalId, now);
		audit.record(AuditEntry.of("PAYOUT_ACCOUNT_CHANGE_REQUESTED", AuditOutcome.SUCCESS, actor.userId(), "payout-account",
				professionalId.toString(), Map.of()));
		applyDue(professionalId, now);
		return PayoutAccountView.of(payouts.findAccount(professionalId).orElseThrow());
	}

	/** Cancels the change that is waiting. Idempotent. */
	@Transactional("paymentsTx")
	public PayoutAccountView cancelPending() {
		Actor actor = CurrentActor.require();
		UUID professionalId = ownProfessional(actor);
		Instant now = clock.instant();
		PayoutAccount account = payouts.lockAccount(professionalId).orElse(null);
		if (account != null && payouts.clearPending(professionalId, now)) {
			payouts.enqueueNotification(NotificationKind.PAYOUT_ACCOUNT_CHANGE_CANCELLED.name(), account.userId(), professionalId, now);
			audit.record(AuditEntry.of("PAYOUT_ACCOUNT_CHANGE_CANCELLED", AuditOutcome.SUCCESS, actor.userId(), "payout-account",
					professionalId.toString(), Map.of()));
		}
		return PayoutAccountView.of(payouts.findAccount(professionalId).orElse(null));
	}

	/** Makes waiting changes active once their delay has passed and no payout is open. The sweep calls this. */
	@Transactional("paymentsTx")
	public int promoteDue() {
		Instant now = clock.instant();
		int promoted = 0;
		List<PayoutAccount> due = payouts.findDuePending(now, BATCH);
		for (PayoutAccount a : due) {
			promoted += applyDue(a.professionalId(), now) ? 1 : 0;
		}
		return promoted;
	}

	/** Applies the waiting change if it is due and nothing is in flight. Takes the professional's lock. */
	boolean applyDue(UUID professionalId, Instant now) {
		PayoutAccount account = payouts.lockAccount(professionalId).orElse(null);
		if (account == null || !account.hasPending() || account.pendingEffectiveAt().isAfter(now)
				|| payouts.hasOpenPayout(professionalId)) {
			return false;
		}
		if (!payouts.promotePending(professionalId, now)) {
			return false;
		}
		payouts.enqueueNotification(NotificationKind.PAYOUT_ACCOUNT_CHANGED.name(), account.userId(), professionalId, now);
		audit.record(AuditEntry.of("PAYOUT_ACCOUNT_CHANGE_APPLIED", AuditOutcome.SUCCESS, null, "payout-account",
				professionalId.toString(), Map.of()));
		return true;
	}

	/**
	 * The caller's own professional profile, whatever its standing, or {@code 403}. For reading what is theirs and for
	 * withdrawing a request, which must stay possible after a suspension.
	 */
	UUID ownProfessional(Actor actor) {
		return professionals.findByUser(actor.userId()).orElseThrow(() -> new Forbidden("Access is denied.")).professionalId();
	}

	/**
	 * The caller's professional profile if it is verified and current and the profession holds {@code permission} in the rights
	 * table; otherwise {@code 403} without saying which test failed. For anything that moves money.
	 */
	UUID currentProfessional(Actor actor, Permission permission) {
		UUID id = ownProfessional(actor);
		var current = catalogue.findDiscoverable(List.of(id), null).stream().findFirst()
				.orElseThrow(() -> new Forbidden("Access is denied."));
		if (!AccessMatrix.of("PROFESSION:" + current.professionCode()).contains(permission)) {
			throw new Forbidden("Access is denied.");
		}
		return id;
	}

	/** The destination as the provider needs it: decrypted for one call and never kept. */
	String reveal(PayoutAccount account) {
		return cipher.decrypt(account.activeCipher(), "payout-account|" + account.professionalId());
	}

	/** Accepts +255…, 255… and 0… with spaces or hyphens; refuses anything else. Returns {@code 255XXXXXXXXX}. */
	static String normalise(String input) {
		if (input == null || input.length() > 20) {
			throw new RuleViolation("Enter a mobile number such as 0712 345 678.");
		}
		String s = SEPARATORS.matcher(input.strip()).replaceAll("");
		if (s.startsWith("+")) {
			s = s.substring(1);
		}
		else if (s.startsWith("0")) {
			s = "255" + s.substring(1);
		}
		if (!NUMBER.matcher(s).matches()) {
			throw new RuleViolation("Enter a mobile number such as 0712 345 678.");
		}
		return s;
	}

	static String mask(String number) {
		return number.substring(0, 3) + "*****" + number.substring(number.length() - 3);
	}
}
