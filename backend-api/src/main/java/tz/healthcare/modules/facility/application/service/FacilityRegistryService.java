package tz.healthcare.modules.facility.application.service;

import java.time.Instant;
import java.time.LocalDate;
import java.util.List;
import java.util.Map;
import java.util.Optional;
import java.util.UUID;

import org.springframework.stereotype.Service;
import org.springframework.transaction.annotation.Transactional;

import tz.healthcare.modules.facility.application.dto.FacilityDtos.AffiliationDecisionCommand;
import tz.healthcare.modules.facility.application.dto.FacilityDtos.AffiliationRequestCommand;
import tz.healthcare.modules.facility.application.dto.FacilityDtos.AffiliationView;
import tz.healthcare.modules.facility.application.dto.FacilityDtos.FacilityDecisionCommand;
import tz.healthcare.modules.facility.application.dto.FacilityDtos.FacilityQueueItem;
import tz.healthcare.modules.facility.application.dto.FacilityDtos.FacilityView;
import tz.healthcare.modules.facility.application.dto.FacilityDtos.HoursView;
import tz.healthcare.modules.facility.application.dto.FacilityDtos.LicenceInput;
import tz.healthcare.modules.facility.application.dto.FacilityDtos.LicenceView;
import tz.healthcare.modules.facility.application.dto.FacilityDtos.RegisterFacilityCommand;
import tz.healthcare.modules.facility.domain.enums.AffiliationStatus;
import tz.healthcare.modules.facility.domain.enums.FacilityStatus;
import tz.healthcare.modules.facility.domain.enums.FacilityType;
import tz.healthcare.modules.facility.domain.enums.LicenceStatus;
import tz.healthcare.modules.facility.domain.enums.WorkArrangement;
import tz.healthcare.modules.facility.domain.enums.MemberRole;
import tz.healthcare.modules.facility.domain.model.Affiliation;
import tz.healthcare.modules.facility.domain.model.Facility;
import tz.healthcare.modules.facility.domain.model.FacilityLicence;
import tz.healthcare.modules.facility.domain.model.GeoPoint;
import tz.healthcare.modules.facility.domain.repository.FacilityRepository;
import tz.healthcare.shared.audit.AuditEntry;
import tz.healthcare.shared.audit.AuditOutcome;
import tz.healthcare.shared.audit.AuditRecorder;
import tz.healthcare.shared.error.DomainExceptions.Conflict;
import tz.healthcare.shared.idempotency.IdempotencyKey;
import tz.healthcare.shared.validation.PlainText;
import tz.healthcare.shared.error.DomainExceptions.Forbidden;
import tz.healthcare.shared.error.DomainExceptions.NotFound;
import tz.healthcare.shared.error.DomainExceptions.RuleViolation;
import tz.healthcare.shared.model.Jurisdiction;
import tz.healthcare.shared.ports.ProfessionalDirectory;
import tz.healthcare.shared.security.AccessMatrix;
import tz.healthcare.shared.security.Actor;
import tz.healthcare.shared.security.CurrentActor;
import tz.healthcare.shared.security.Permission;

/**
 * Facility registration, verification and staff affiliation (HCP-PRD-001 section 7, HCP-CLIN-002 section 6).
 *
 * <p>Facility context always comes from the caller's membership row, never from a client-supplied tenant id. A
 * caller who is not a member of a facility gets "not found", so the existence of a facility is not revealed. A
 * facility is verified independently of its professionals, and a professional cannot approve their own
 * affiliation.
 */
@Service
public class FacilityRegistryService {

	private static final int MAX_PENDING_PER_USER = 5;
	private static final int MAX_PAGE = 50;

	private final FacilityRepository repository;
	private final ProfessionalDirectory professionals;
	private final AuditRecorder audit;
	private final tz.healthcare.shared.crypto.FieldCipher cipher;

	FacilityRegistryService(FacilityRepository repository, ProfessionalDirectory professionals, AuditRecorder audit,
			tz.healthcare.shared.crypto.FieldCipher cipher) {
		this.repository = repository;
		this.professionals = professionals;
		this.audit = audit;
		this.cipher = cipher;
	}

	// ---- registration and reading ----

	/**
	 * Registers a facility. With an idempotency key, a retry returns the facility the first request created instead of
	 * a second one.
	 */
	@Transactional("facilitiesTx")
	public FacilityView register(RegisterFacilityCommand c, String idempotencyKey) {
		Actor actor = CurrentActor.require();
		String key = IdempotencyKey.validate(idempotencyKey);
		String requestHash = key == null ? null : cipher.blindIndex("facility.register|" + c);
		if (key != null) {
			var prior = repository.findIdempotent(actor.userId(), key);
			if (prior.isPresent()) {
				IdempotencyKey.requireSameRequest(prior.get(), requestHash);
				return get(prior.get().resourceId());
			}
		}
		FacilityType type = parse(FacilityType.class, c.facilityType());
		Jurisdiction jurisdiction = parseJurisdiction(c.jurisdiction());
		GeoPoint point = new GeoPoint(c.latitude(), c.longitude());
		String legalName = text(c.legalName(), 2, 160);
		String address = text(c.addressText(), 5, 240);
		String trading = optional(c.tradingName(), 160);
		String hfr = optional(c.hfrIdentifier(), 32);
		if (hfr != null && !hfr.matches("^[A-Za-z0-9/._-]{3,32}$")) {
			throw new RuleViolation("The facility identifier is not valid.");
		}
		FacilityLicence licence = licence(c);
		if (repository.countSubmittedBy(actor.userId()) >= MAX_PENDING_PER_USER) {
			throw new RuleViolation("Too many facilities are waiting for verification.");
		}
		Facility facility = new Facility(UUID.randomUUID(), legalName, trading, type, jurisdiction, hfr, address, point,
				FacilityStatus.SUBMITTED, actor.userId(), Instant.now(), null, null, null);
		repository.insertFacility(facility);
		repository.insertLicence(facility.id(), licence);
		repository.insertMember(facility.id(), actor.userId(), MemberRole.OWNER);
		if (key != null) {
			repository.storeIdempotent(actor.userId(), key, requestHash, facility.id(), Instant.now());
		}
		audit.record(AuditEntry.of("FACILITY_SUBMITTED", AuditOutcome.SUCCESS, actor.userId(), "facility",
				facility.id().toString(), Map.of()));
		return view(facility, List.of(licence), MemberRole.OWNER.name());
	}

	@Transactional(value = "facilitiesTx", readOnly = true)
	public List<FacilityView> mine() {
		Actor actor = CurrentActor.require();
		return repository.findByMember(actor.userId()).stream()
				.map(f -> view(f, repository.findLicences(f.id()),
						repository.findActiveMemberRole(f.id(), actor.userId()).map(Enum::name).orElse(null)))
				.toList();
	}

	/** A member sees their facility; a verification officer sees any. Everyone else gets "not found". */
	@Transactional(value = "facilitiesTx", readOnly = true)
	public FacilityView get(UUID id) {
		Actor actor = CurrentActor.require();
		Optional<MemberRole> role = repository.findActiveMemberRole(id, actor.userId());
		if (role.isEmpty() && !actor.can(Permission.FACILITY_VERIFY)) {
			throw new NotFound("Facility not found.");
		}
		Facility facility = repository.findFacility(id).orElseThrow(() -> new NotFound("Facility not found."));
		return view(facility, repository.findLicences(id), role.map(Enum::name).orElse(null));
	}

	// ---- verification officer ----

	@Transactional(value = "facilitiesTx", readOnly = true)
	public List<FacilityQueueItem> queue(String status, int page, int size) {
		FacilityStatus wanted = status == null ? FacilityStatus.SUBMITTED : parse(FacilityStatus.class, status);
		int limit = Math.max(1, Math.min(size, MAX_PAGE));
		return repository.findByStatus(wanted, limit, Math.max(0, page) * limit).stream()
				.map(f -> new FacilityQueueItem(f.id(), f.legalName(), f.type().name(), f.jurisdiction().code(),
						f.status().name(), f.submittedAt()))
				.toList();
	}

	@Transactional("facilitiesTx")
	public String decide(UUID id, FacilityDecisionCommand c) {
		Actor actor = CurrentActor.require();
		Facility facility = repository.findFacility(id).orElseThrow(() -> new NotFound("Facility not found."));
		if (facility.createdBy().equals(actor.userId())) {
			throw new Forbidden("A reviewer cannot decide their own submission.");
		}
		String decision = c.decision() == null ? "" : c.decision();
		String reason = optional(c.reason(), 300);
		String source = optional(c.sourceReference(), 200);
		FacilityStatus target;
		switch (decision) {
			case "APPROVE" -> {
				if (source == null || source.length() < 5) {
					throw new RuleViolation("Approval needs the source that was checked.");
				}
				target = FacilityStatus.VERIFIED;
			}
			case "REJECT" -> {
				if (reason == null || reason.length() < 10) {
					throw new RuleViolation("A reason of at least 10 characters is required.");
				}
				target = FacilityStatus.REJECTED;
			}
			default -> throw new RuleViolation("The decision is not valid.");
		}
		Instant now = Instant.now();
		if (!repository.transition(id, FacilityStatus.SUBMITTED, target, actor.userId(), now, reason, source)) {
			throw new Conflict("The facility is not awaiting a decision.");
		}
		// The licences submitted with the application were checked as part of this decision.
		repository.decideLicencesOf(id, LicenceStatus.SUBMITTED,
				target == FacilityStatus.VERIFIED ? LicenceStatus.VERIFIED : LicenceStatus.REJECTED, actor.userId(), now,
				source);
		audit.record(AuditEntry.of("FACILITY_DECISION", AuditOutcome.SUCCESS, actor.userId(), "facility", id.toString(),
				Map.of("decision", decision)));
		return target.name();
	}

	@Transactional("facilitiesTx")
	public String suspend(UUID id, String reason) {
		Actor actor = CurrentActor.require();
		String why = text(reason, 10, 300);
		Facility facility = repository.findFacility(id).orElseThrow(() -> new NotFound("Facility not found."));
		if (facility.createdBy().equals(actor.userId())) {
			throw new Forbidden("A reviewer cannot act on their own submission.");
		}
		if (!repository.transition(id, FacilityStatus.VERIFIED, FacilityStatus.SUSPENDED, actor.userId(),
				Instant.now(), why, null)) {
			throw new Conflict("Only a verified facility can be suspended.");
		}
		audit.record(AuditEntry.of("FACILITY_SUSPENDED", AuditOutcome.SUCCESS, actor.userId(), "facility",
				id.toString(), Map.of()));
		return FacilityStatus.SUSPENDED.name();
	}

	// ---- affiliations ----

	@Transactional("facilitiesTx")
	public AffiliationView requestAffiliation(UUID facilityId, AffiliationRequestCommand c) {
		Actor actor = CurrentActor.require();
		ProfessionalDirectory.ProfessionalRef professional = professionals.findByUser(actor.userId())
				.orElseThrow(() -> new RuleViolation("A professional application is needed first."));
		// Professionals search verified facilities only; any other facility looks like it does not exist.
		Facility facility = repository.findFacility(facilityId).filter(f -> f.status() == FacilityStatus.VERIFIED)
				.orElseThrow(() -> new NotFound("Facility not found."));
		WorkArrangement arrangement = parse(WorkArrangement.class, c.workArrangement());
		LocalDate today = LocalDate.now();
		LocalDate start = c.startDate();
		if (start == null || start.isBefore(today.minusYears(60)) || start.isAfter(today.plusYears(1))) {
			throw new RuleViolation("The start date is not valid.");
		}
		if (c.current() == null) {
			throw new RuleViolation("Say whether the affiliation is current.");
		}
		LocalDate end = c.endDate();
		if (c.current() ? end != null : (end == null || end.isBefore(start) || end.isAfter(today))) {
			throw new RuleViolation("The end date is not valid for this affiliation.");
		}
		Affiliation affiliation = new Affiliation(UUID.randomUUID(), facility.id(), professional.professionalId(),
				actor.userId(), text(c.roleAtFacility(), 2, 60), optional(c.department(), 60), AffiliationStatus.PENDING,
				Instant.now(), start, arrangement, c.current(), end);
		repository.insertAffiliation(affiliation);
		audit.record(AuditEntry.of("AFFILIATION_REQUESTED", AuditOutcome.SUCCESS, actor.userId(), "affiliation",
				affiliation.id().toString(), Map.of()));
		return view(affiliation);
	}

	@Transactional(value = "facilitiesTx", readOnly = true)
	public List<AffiliationView> affiliations(UUID facilityId, String status) {
		requireAdmin(facilityId);
		AffiliationStatus wanted = status == null ? AffiliationStatus.PENDING : parse(AffiliationStatus.class, status);
		return repository.findAffiliations(facilityId, wanted).stream().map(FacilityRegistryService::view).toList();
	}

	@Transactional("facilitiesTx")
	public AffiliationView decideAffiliation(UUID facilityId, UUID affiliationId, AffiliationDecisionCommand c) {
		Actor actor = CurrentActor.require();
		requireAdmin(facilityId);
		AffiliationStatus target = switch (c.decision() == null ? "" : c.decision()) {
			case "APPROVE" -> AffiliationStatus.APPROVED;
			case "REJECT" -> AffiliationStatus.REJECTED;
			default -> throw new RuleViolation("The decision is not valid.");
		};
		Facility facility = repository.findFacility(facilityId).orElseThrow(() -> new NotFound("Facility not found."));
		if (facility.status() != FacilityStatus.VERIFIED) {
			throw new RuleViolation("The facility is not verified.");
		}
		// The affiliation is looked up inside this facility, so an id from another facility is "not found".
		Affiliation affiliation = repository.findAffiliation(facilityId, affiliationId)
				.orElseThrow(() -> new NotFound("Affiliation not found."));
		if (affiliation.userId().equals(actor.userId())) {
			throw new Forbidden("A professional cannot approve their own affiliation.");
		}
		if (!repository.decideAffiliation(affiliationId, AffiliationStatus.PENDING, target, actor.userId(), Instant.now())) {
			throw new Conflict("The request was already decided.");
		}
		audit.record(AuditEntry.of("AFFILIATION_DECIDED", AuditOutcome.SUCCESS, actor.userId(), "affiliation",
				affiliationId.toString(), Map.of("decision", c.decision())));
		return view(repository.findAffiliation(facilityId, affiliationId).orElseThrow());
	}

	// ---- helpers ----

	private void requireAdmin(UUID facilityId) {
		MemberRole role = repository.findActiveMemberRole(facilityId, CurrentActor.require().userId()).orElse(null);
		if (role == null || !AccessMatrix.facilityRoleHolds(role.name(), Permission.FACILITY_LICENCE_SUBMIT)) {
			throw new NotFound("Facility not found.");
		}
	}

	private static FacilityLicence licence(RegisterFacilityCommand c) {
		return newLicence(c.licence());
	}

	/** A licence as claimed: it is {@code SUBMITTED} until an officer verifies it against its source. */
	static FacilityLicence newLicence(LicenceInput input) {
		if (input == null) {
			throw new RuleViolation("A licence is required.");
		}
		LocalDate validTo = input.validTo();
		if (validTo == null || !validTo.isAfter(LocalDate.now())) {
			throw new RuleViolation("The licence end date must be in the future.");
		}
		return new FacilityLicence(UUID.randomUUID(), text(input.authority(), 2, 60), text(input.licenceType(), 2, 60),
				text(input.licenceNumber(), 2, 60), validTo, LicenceStatus.SUBMITTED);
	}

	private FacilityView view(Facility f, List<FacilityLicence> licences, String myRole) {
		LocalDate today = LocalDate.now();
		boolean operational = f.status() == FacilityStatus.VERIFIED && licences.stream().anyMatch(l -> l.isValidOn(today));
		return new FacilityView(f.id(), f.legalName(), f.tradingName(), f.type().name(), f.jurisdiction().code(),
				f.hfrIdentifier(), f.addressText(), f.location().latitude(), f.location().longitude(),
				f.status().name(),
				licences.stream().map(l -> new LicenceView(l.id(), l.authority(), l.licenceType(), l.licenceNumber(),
						l.validTo(), l.status().name(), l.isValidOn(today))).toList(),
				repository.findHours(f.id()).stream().map(h -> new HoursView(h.weekday(), h.opens(), h.closes()))
						.toList(),
				operational, myRole);
	}

	private static AffiliationView view(Affiliation a) {
		return new AffiliationView(a.id(), a.roleAtFacility(), a.department(), a.status().name(), a.requestedAt(),
				a.startDate(), a.workArrangement().name(), a.current(), a.endDate());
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

	static String text(String value, int min, int max) {
		String t = value == null ? "" : value.strip();
		if (t.length() < min || t.length() > max) {
			throw new RuleViolation("A value is missing or the wrong length.");
		}
		return PlainText.check(t);
	}

	static String optional(String value, int max) {
		if (value == null || value.isBlank()) {
			return null;
		}
		String t = value.strip();
		if (t.length() > max) {
			throw new RuleViolation("A value is too long.");
		}
		return PlainText.check(t);
	}
}
