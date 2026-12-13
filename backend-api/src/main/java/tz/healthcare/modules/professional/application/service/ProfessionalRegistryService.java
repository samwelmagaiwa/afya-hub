package tz.healthcare.modules.professional.application.service;

import java.time.Instant;
import java.time.LocalDate;
import java.time.temporal.ChronoUnit;
import java.util.List;
import java.util.Map;
import java.util.Optional;
import java.util.UUID;

import org.springframework.stereotype.Service;
import org.springframework.transaction.annotation.Transactional;

import tz.healthcare.modules.professional.application.dto.ProfessionalDtos.DecisionCommand;
import tz.healthcare.modules.professional.application.dto.ProfessionalDtos.LookupCommand;
import tz.healthcare.modules.professional.application.dto.ProfessionalDtos.LookupView;
import tz.healthcare.modules.professional.application.dto.ProfessionalDtos.ProfessionalView;
import tz.healthcare.modules.professional.application.dto.ProfessionalDtos.ResubmitCommand;
import tz.healthcare.modules.professional.application.dto.ProfessionalDtos.ReviewDetail;
import tz.healthcare.modules.professional.application.dto.ProfessionalDtos.ReviewQueueItem;
import tz.healthcare.modules.professional.application.dto.ProfessionalDtos.SubmitCommand;
import tz.healthcare.modules.professional.application.port.RegistryAdapter;
import tz.healthcare.modules.professional.domain.enums.DecisionKind;
import tz.healthcare.modules.professional.domain.enums.LookupOutcome;
import tz.healthcare.modules.professional.domain.enums.Profession;
import tz.healthcare.modules.professional.domain.enums.ProfessionalStatus;
import tz.healthcare.modules.professional.domain.model.Eligibility;
import tz.healthcare.modules.professional.domain.model.ProfessionalProfile;
import tz.healthcare.modules.professional.domain.model.ProfessionalRegistration;
import tz.healthcare.modules.professional.domain.model.RegistrationNumber;
import tz.healthcare.modules.professional.domain.model.RegistryLookup;
import tz.healthcare.modules.professional.domain.model.ReviewDecision;
import tz.healthcare.modules.professional.domain.repository.ProfessionalRepository;
import tz.healthcare.shared.audit.AuditEntry;
import tz.healthcare.shared.audit.AuditOutcome;
import tz.healthcare.shared.audit.AuditRecorder;
import tz.healthcare.shared.crypto.FieldCipher;
import tz.healthcare.shared.error.DomainExceptions.Conflict;
import tz.healthcare.shared.error.DomainExceptions.Forbidden;
import tz.healthcare.shared.error.DomainExceptions.NotFound;
import tz.healthcare.shared.error.DomainExceptions.RuleViolation;
import tz.healthcare.shared.validation.PlainText;
import tz.healthcare.shared.model.Jurisdiction;
import tz.healthcare.shared.ports.ProfessionalDirectory;
import tz.healthcare.shared.security.Actor;
import tz.healthcare.shared.security.CurrentActor;

/**
 * Professional onboarding and manual verification (HCP-PRD-001 section 6, HCP-CLIN-002 sections 3, 5, 17, 21).
 *
 * <p>Fail closed: nothing becomes VERIFIED except through a verification officer's decision, and an applicant can
 * never approve themselves. Regulator-sourced facts are written only by that decision. The registration number is
 * stored encrypted; the keyed hash detects two accounts claiming the same number.
 */
@Service
public class ProfessionalRegistryService implements ProfessionalDirectory {

	private static final long LOOKUP_VALID_HOURS = 24;
	private static final int MAX_PAGE = 50;

	private final ProfessionalRepository repository;
	private final RegistryAdapter registry;
	private final AuditRecorder audit;
	private final FieldCipher cipher;

	ProfessionalRegistryService(ProfessionalRepository repository, RegistryAdapter registry, AuditRecorder audit,
			FieldCipher cipher) {
		this.repository = repository;
		this.registry = registry;
		this.audit = audit;
		this.cipher = cipher;
	}

	@Override
	@Transactional(value = "professionalsTx", readOnly = true)
	public Optional<ProfessionalRef> findByUser(UUID userId) {
		return repository.findProfileByUser(userId).map(p -> new ProfessionalRef(p.id(), p.userId()));
	}

	// ---- applicant ----

	@Transactional("professionalsTx")
	public LookupView lookup(LookupCommand command) {
		Actor actor = CurrentActor.require();
		Profession profession = parse(Profession.class, command.profession());
		Jurisdiction jurisdiction = parseJurisdiction(command.jurisdiction());
		RegistrationNumber number = new RegistrationNumber(command.registrationNumber());
		String authority = profession.authorityFor(jurisdiction);

		LookupOutcome outcome;
		try {
			outcome = registry.lookup(authority, number.value(), profession, jurisdiction);
		}
		catch (RuntimeException ex) {
			outcome = LookupOutcome.UNAVAILABLE; // a failing adapter never produces a match
		}
		Instant now = Instant.now();
		RegistryLookup lookup = new RegistryLookup(UUID.randomUUID(), actor.userId(), profession, jurisdiction,
				authority, cipher.encrypt(number.value(), "professionals.registry_lookups:" + actor.userId()),
				cipher.blindIndex(authority + ":" + number.value()), outcome,
				now.plus(LOOKUP_VALID_HOURS, ChronoUnit.HOURS), null);
		repository.insertLookup(lookup);
		audit.record(AuditEntry.of("REGISTRY_LOOKUP", AuditOutcome.SUCCESS, actor.userId(), "registry_lookup",
				lookup.id().toString(), Map.of()));
		return new LookupView(lookup.id(), outcome.name(), "MANUAL_VERIFICATION", lookup.expiresAt());
	}

	@Transactional("professionalsTx")
	public ProfessionalView submit(SubmitCommand command) {
		Actor actor = CurrentActor.require();
		String displayName = requireText(command.displayName(), 2, 120);
		String summary = optionalText(command.qualificationSummary(), 500);
		Instant now = Instant.now();

		RegistryLookup lookup = repository.findLookup(command.lookupId())
				.filter(l -> l.userId().equals(actor.userId())) // someone else's lookup looks like a missing one
				.orElseThrow(() -> new NotFound("Lookup not found."));
		if (!lookup.isUsable(now)) {
			throw new Conflict("The lookup has expired or was already used.");
		}
		if (repository.findProfileByUser(actor.userId()).isPresent()) {
			throw new Conflict("A professional application already exists for this account.");
		}
		if (!repository.markLookupUsed(lookup.id(), now)) {
			throw new Conflict("The lookup has expired or was already used.");
		}
		boolean duplicate = repository.existsOtherClaim(lookup.authorityCode(), lookup.numberBlindIndex());
		ProfessionalProfile profile = new ProfessionalProfile(UUID.randomUUID(), actor.userId(), lookup.profession(),
				lookup.jurisdiction(), displayName, summary, ProfessionalStatus.SUBMITTED, duplicate, now, null);
		repository.insertProfile(profile);
		String plain = cipher.decrypt(lookup.numberEnc(), "professionals.registry_lookups:" + actor.userId());
		repository.insertRegistration(new ProfessionalRegistration(profile.id(), lookup.authorityCode(),
				cipher.encrypt(plain, registrationContext(profile.id())), lookup.numberBlindIndex(), "UNVERIFIED",
				null, null, null, null, false));
		repository.insertEvent(profile.id(), "SUBMITTED", actor.userId(), null, null, ProfessionalStatus.SUBMITTED);
		audit.record(AuditEntry.of("PROFESSIONAL_SUBMITTED", AuditOutcome.SUCCESS, actor.userId(), "professional",
				profile.id().toString(), Map.of()));
		return ownView(profile, repository.findRegistration(profile.id()).orElseThrow());
	}

	@Transactional(value = "professionalsTx", readOnly = true)
	public ProfessionalView me() {
		ProfessionalProfile profile = repository.findProfileByUser(CurrentActor.require().userId())
				.orElseThrow(() -> new NotFound("No professional application for this account."));
		return ownView(profile, repository.findRegistration(profile.id()).orElseThrow());
	}

	/** The applicant answers an information request. Registration facts cannot be changed here. */
	@Transactional("professionalsTx")
	public ProfessionalView resubmit(ResubmitCommand command) {
		Actor actor = CurrentActor.require();
		ProfessionalProfile profile = repository.findProfileByUser(actor.userId())
				.orElseThrow(() -> new NotFound("No professional application for this account."));
		String summary = optionalText(command.qualificationSummary(), 500);
		if (!repository.resubmit(profile.id(), summary, Instant.now())) {
			throw new Conflict("The application is not waiting for more information.");
		}
		repository.insertEvent(profile.id(), "RESUBMITTED", actor.userId(), null, null, ProfessionalStatus.SUBMITTED);
		audit.record(AuditEntry.success("PROFESSIONAL_RESUBMITTED", actor.userId(), "professional",
				profile.id().toString()));
		return me();
	}

	// ---- verification officer ----

	@Transactional(value = "professionalsTx", readOnly = true)
	public List<ReviewQueueItem> queue(String status, int page, int size) {
		ProfessionalStatus wanted = status == null ? ProfessionalStatus.SUBMITTED : parse(ProfessionalStatus.class, status);
		int limit = Math.max(1, Math.min(size, MAX_PAGE));
		int offset = Math.max(0, page) * limit;
		return repository.findByStatus(wanted, limit, offset).stream()
				.map(p -> new ReviewQueueItem(p.id(), p.displayName(), p.profession().name(), p.jurisdiction().code(),
						p.status().name(), p.submittedAt(), p.duplicateClaim()))
				.toList();
	}

	/** Shows the full registration number so the officer can check the council's register. Every view is audited. */
	@Transactional("professionalsTx")
	public ReviewDetail detail(UUID id) {
		ProfessionalProfile p = repository.findProfile(id).orElseThrow(() -> new NotFound("Application not found."));
		ProfessionalRegistration r = repository.findRegistration(id).orElseThrow();
		String number = cipher.decrypt(r.numberEnc(), registrationContext(id));
		audit.record(AuditEntry.success("PROFESSIONAL_REGISTRATION_VIEWED", CurrentActor.require().userId(),
				"professional", id.toString()));
		return new ReviewDetail(p.id(), p.displayName(), p.profession().name(), p.jurisdiction().code(),
				p.qualificationSummary(), p.status().name(), p.duplicateClaim(), r.authorityCode(), number,
				p.submittedAt());
	}

	@Transactional("professionalsTx")
	public String decide(UUID id, DecisionCommand command) {
		Actor actor = CurrentActor.require();
		ReviewDecision decision = new ReviewDecision(parse(DecisionKind.class, command.decision()), command.reason(),
				command.sourceReference(), command.licenceValidTo(), command.restrictions());
		ProfessionalProfile profile = repository.findProfile(id).orElseThrow(() -> new NotFound("Application not found."));
		if (profile.userId().equals(actor.userId())) {
			throw new Forbidden("A reviewer cannot decide their own application.");
		}
		ProfessionalStatus target = switch (decision.kind()) {
			case APPROVE -> ProfessionalStatus.VERIFIED;
			case REJECT -> ProfessionalStatus.REJECTED;
			case REQUEST_INFO -> ProfessionalStatus.INFO_REQUESTED;
		};
		Instant now = Instant.now();
		// Source facts first: this fails (and everything rolls back) if another professional already holds the number.
		if (decision.kind() == DecisionKind.APPROVE) {
			repository.markVerified(id, decision.licenceValidTo(), decision.sourceReference(), decision.restrictions(), now);
		}
		// Compare-and-set: of two concurrent decisions only one finds the application still awaiting a decision.
		if (!repository.transition(id, ProfessionalStatus.SUBMITTED, target, now)) {
			throw new Conflict("The application is not awaiting a decision.");
		}
		repository.insertEvent(id, "DECISION_" + decision.kind().name(), actor.userId(), decision.sourceReference(),
				decision.reason(), target);
		audit.record(AuditEntry.of("PROFESSIONAL_DECISION", AuditOutcome.SUCCESS, actor.userId(), "professional",
				id.toString(), Map.of("decision", decision.kind().name())));
		return target.name();
	}

	@Transactional("professionalsTx")
	public String suspend(UUID id, String reason) {
		Actor actor = CurrentActor.require();
		String why = requireText(reason, 10, 300);
		ProfessionalProfile profile = repository.findProfile(id).orElseThrow(() -> new NotFound("Application not found."));
		if (profile.userId().equals(actor.userId())) {
			throw new Forbidden("A reviewer cannot act on their own application.");
		}
		if (!repository.transition(id, ProfessionalStatus.VERIFIED, ProfessionalStatus.SUSPENDED, Instant.now())) {
			throw new Conflict("Only a verified professional can be suspended.");
		}
		repository.markNotVerified(id, "SUSPENDED");
		repository.insertEvent(id, "SUSPENDED", actor.userId(), null, why, ProfessionalStatus.SUSPENDED);
		audit.record(AuditEntry.of("PROFESSIONAL_SUSPENDED", AuditOutcome.SUCCESS, actor.userId(), "professional",
				id.toString(), Map.of()));
		return ProfessionalStatus.SUSPENDED.name();
	}

	// ---- helpers ----

	private ProfessionalView ownView(ProfessionalProfile p, ProfessionalRegistration r) {
		String number = cipher.decrypt(r.numberEnc(), registrationContext(p.id()));
		return new ProfessionalView(p.id(), p.profession().name(), p.jurisdiction().code(), p.displayName(),
				p.qualificationSummary(), p.status().name(), new RegistrationNumber(number).masked(),
				Eligibility.isBookable(p, r, LocalDate.now()), r.validTo(), label(p.status()));
	}

	/** Neutral labels (HCP-UX-004 section 5): never "Verified" while a decision is pending. */
	private static String label(ProfessionalStatus status) {
		return switch (status) {
			case SUBMITTED -> "Verification pending";
			case INFO_REQUESTED -> "More information needed";
			case VERIFIED -> "Verified by the platform";
			case REJECTED -> "Not eligible for booking";
			case SUSPENDED -> "Suspended";
		};
	}

	private static String registrationContext(UUID professionalId) {
		return "professionals.professional_registrations.registration_number:" + professionalId;
	}

	private static <E extends Enum<E>> E parse(Class<E> type, String value) {
		try {
			return Enum.valueOf(type, value);
		}
		catch (IllegalArgumentException | NullPointerException ex) {
			throw new RuleViolation("The value is not valid.");
		}
	}

	private static Jurisdiction parseJurisdiction(String value) {
		try {
			return Jurisdiction.fromCode(value);
		}
		catch (IllegalArgumentException ex) {
			throw new RuleViolation("The jurisdiction is not valid.");
		}
	}

	private static String requireText(String value, int min, int max) {
		String text = value == null ? "" : value.strip();
		if (text.length() < min || text.length() > max) {
			throw new RuleViolation("A value is missing or the wrong length.");
		}
		return PlainText.check(text);
	}

	private static String optionalText(String value, int max) {
		if (value == null || value.isBlank()) {
			return null;
		}
		String text = value.strip();
		if (text.length() > max) {
			throw new RuleViolation("A value is too long.");
		}
		return PlainText.check(text);
	}
}
