package tz.healthcare.modules.facility.application.service;

import java.time.Instant;
import java.util.HashSet;
import java.util.List;
import java.util.EnumSet;
import java.util.EnumMap;
import java.util.Locale;
import java.util.Map;
import java.util.Set;
import java.util.UUID;
import java.util.stream.Collectors;

import org.springframework.stereotype.Service;
import org.springframework.transaction.annotation.Transactional;

import tz.healthcare.modules.facility.application.dto.FacilityDtos.BranchCommand;
import tz.healthcare.modules.facility.application.dto.FacilityDtos.BranchView;
import tz.healthcare.modules.facility.application.dto.FacilityDtos.ChangeView;
import tz.healthcare.modules.facility.application.dto.FacilityDtos.FacilitySummary;
import tz.healthcare.modules.facility.application.dto.FacilityDtos.FacilityView;
import tz.healthcare.modules.facility.application.dto.FacilityDtos.HoursInput;
import tz.healthcare.modules.facility.application.dto.FacilityDtos.LicenceDecisionCommand;
import tz.healthcare.modules.facility.application.dto.FacilityDtos.LicenceInput;
import tz.healthcare.modules.facility.application.dto.FacilityDtos.LicenceView;
import tz.healthcare.modules.facility.application.dto.FacilityDtos.ProfileUpdateCommand;
import tz.healthcare.modules.facility.application.dto.FacilityDtos.ServiceOffer;
import tz.healthcare.modules.facility.domain.enums.FacilityStatus;
import tz.healthcare.modules.facility.domain.enums.FacilityType;
import tz.healthcare.modules.facility.domain.enums.LicenceStatus;
import tz.healthcare.modules.facility.domain.enums.MemberRole;
import tz.healthcare.modules.facility.domain.model.Branch;
import tz.healthcare.modules.facility.domain.model.ChangeEvent;
import tz.healthcare.modules.facility.domain.model.Facility;
import tz.healthcare.modules.facility.domain.model.FacilityLicence;
import tz.healthcare.modules.facility.domain.model.GeoPoint;
import tz.healthcare.modules.facility.domain.model.OperatingHours;
import tz.healthcare.modules.facility.domain.repository.FacilityRepository;
import tz.healthcare.shared.audit.AuditEntry;
import tz.healthcare.shared.audit.AuditOutcome;
import tz.healthcare.shared.audit.AuditRecorder;
import tz.healthcare.shared.error.DomainExceptions.Conflict;
import tz.healthcare.shared.error.DomainExceptions.Forbidden;
import tz.healthcare.shared.error.DomainExceptions.NotFound;
import tz.healthcare.shared.error.DomainExceptions.RuleViolation;
import tz.healthcare.shared.model.Jurisdiction;
import tz.healthcare.shared.model.ServiceFamily;
import tz.healthcare.shared.model.ServiceMode;
import tz.healthcare.shared.security.AccessMatrix;
import tz.healthcare.shared.security.Actor;
import tz.healthcare.shared.security.CurrentActor;
import tz.healthcare.shared.security.Permission;

/**
 * What a facility owns after registration: its licences, name and address, opening hours and branches, each change
 * written to an append-only history (HCP-PRD-001 section 7), plus the search professionals use to find a verified
 * facility to join. Changes are made only by a facility administrator, found through their membership; anyone else
 * gets "not found". The search shows verified facilities only and only a small public summary.
 */
@Service
public class FacilityProfileService {

	private static final int MAX_LICENCES = 10;
	private static final int MAX_BRANCHES = 50;
	private static final int MAX_SEARCH = 20;
	private static final int MAX_HISTORY = 100;

	private final FacilityRepository repository;
	private final FacilityRegistryService registry;
	private final AuditRecorder audit;

	FacilityProfileService(FacilityRepository repository, FacilityRegistryService registry, AuditRecorder audit) {
		this.repository = repository;
		this.registry = registry;
		this.audit = audit;
	}

	// ---- search ----

	@Transactional(value = "facilitiesTx", readOnly = true)
	public List<FacilitySummary> search(String text, String type, String jurisdiction, int size) {
		String q = text == null ? "" : text.strip();
		if (q.length() < 3 || q.length() > 60) {
			throw new RuleViolation("Search text must be 3 to 60 characters.");
		}
		String wantedType = type == null ? null : parseType(type).name();
		Jurisdiction wantedJurisdiction = jurisdiction == null ? null : parseJurisdiction(jurisdiction);
		int limit = Math.max(1, Math.min(size, MAX_SEARCH));
		return repository.searchVerified(escapeLike(q), wantedType, wantedJurisdiction, limit).stream()
				.map(f -> new FacilitySummary(f.id(), f.tradingName() != null ? f.tradingName() : f.legalName(),
						f.type().name(), f.jurisdiction().code(), f.addressText()))
				.toList();
	}

	// ---- licences ----

	@Transactional("facilitiesTx")
	public LicenceView addLicence(UUID facilityId, LicenceInput input) {
		Actor actor = CurrentActor.require();
		Facility facility = editableFacility(facilityId);
		if (repository.countLicences(facilityId) >= MAX_LICENCES) {
			throw new RuleViolation("The facility has the most licences it can hold.");
		}
		FacilityLicence licence = FacilityRegistryService.newLicence(input);
		repository.insertLicence(facility.id(), licence);
		repository.insertChange(facilityId, new ChangeEvent(actor.userId(), Instant.now(), "LICENCE_ADDED", null,
				clip(licence.authority() + " " + licence.licenceNumber())));
		audit.record(AuditEntry.of("FACILITY_LICENCE_ADDED", AuditOutcome.SUCCESS, actor.userId(), "facility",
				facilityId.toString(), Map.of()));
		return new LicenceView(licence.id(), licence.authority(), licence.licenceType(), licence.licenceNumber(),
				licence.validTo(), licence.status().name(), false);
	}

	/** A verification officer checks a licence against its source. They cannot decide a facility they submitted. */
	@Transactional("facilitiesTx")
	public String decideLicence(UUID facilityId, UUID licenceId, LicenceDecisionCommand c) {
		Actor actor = CurrentActor.require();
		Facility facility = repository.findFacility(facilityId).orElseThrow(() -> new NotFound("Facility not found."));
		if (facility.createdBy().equals(actor.userId())) {
			throw new Forbidden("A reviewer cannot decide their own submission.");
		}
		repository.findLicence(facilityId, licenceId).orElseThrow(() -> new NotFound("Licence not found."));
		String decision = c.decision() == null ? "" : c.decision();
		String reason = FacilityRegistryService.optional(c.reason(), 300);
		String source = FacilityRegistryService.optional(c.sourceReference(), 200);
		LicenceStatus target;
		switch (decision) {
			case "APPROVE" -> {
				if (source == null || source.length() < 5) {
					throw new RuleViolation("Approval needs the source that was checked.");
				}
				target = LicenceStatus.VERIFIED;
			}
			case "REJECT" -> {
				if (reason == null || reason.length() < 10) {
					throw new RuleViolation("A reason of at least 10 characters is required.");
				}
				target = LicenceStatus.REJECTED;
			}
			default -> throw new RuleViolation("The decision is not valid.");
		}
		if (!repository.decideLicence(facilityId, licenceId, LicenceStatus.SUBMITTED, target, actor.userId(),
				Instant.now(), reason, source)) {
			throw new Conflict("The licence is not awaiting a decision.");
		}
		audit.record(AuditEntry.of("FACILITY_LICENCE_DECISION", AuditOutcome.SUCCESS, actor.userId(), "facility",
				facilityId.toString(), Map.of("decision", decision)));
		return target.name();
	}

	// ---- profile, hours and history ----

	@Transactional("facilitiesTx")
	public FacilityView updateProfile(UUID facilityId, ProfileUpdateCommand c) {
		Actor actor = CurrentActor.require();
		Facility facility = editableFacility(facilityId);
		Instant now = Instant.now();

		String trading = facility.tradingName();
		if (c.tradingName() != null) {
			trading = FacilityRegistryService.optional(c.tradingName(), 160);
		}
		String address = facility.addressText();
		if (c.addressText() != null) {
			address = FacilityRegistryService.text(c.addressText(), 5, 240);
		}
		GeoPoint location = facility.location();
		if ((c.latitude() == null) != (c.longitude() == null)) {
			throw new RuleViolation("Latitude and longitude must be given together.");
		}
		if (c.latitude() != null) {
			location = new GeoPoint(c.latitude(), c.longitude());
		}

		record Change(String field, String before, String after) {
		}
		var changes = new java.util.ArrayList<Change>();
		if (!java.util.Objects.equals(trading, facility.tradingName())) {
			changes.add(new Change("TRADING_NAME", facility.tradingName(), trading));
		}
		if (!address.equals(facility.addressText())) {
			changes.add(new Change("ADDRESS", facility.addressText(), address));
		}
		if (location.latitude() != facility.location().latitude()
				|| location.longitude() != facility.location().longitude()) {
			changes.add(new Change("LOCATION", point(facility.location()), point(location)));
		}
		if (!changes.isEmpty()) {
			repository.updateProfile(facilityId, trading, address, location);
		}
		if (c.operatingHours() != null) {
			List<OperatingHours> before = repository.findHours(facilityId);
			List<OperatingHours> after = hours(c.operatingHours());
			if (!before.equals(after)) {
				repository.replaceHours(facilityId, after);
				changes.add(new Change("OPERATING_HOURS", describe(before), describe(after)));
			}
		}
		for (Change change : changes) {
			repository.insertChange(facilityId,
					new ChangeEvent(actor.userId(), now, change.field(), clip(change.before()), clip(change.after())));
		}
		if (!changes.isEmpty()) {
			audit.record(AuditEntry.of("FACILITY_UPDATED", AuditOutcome.SUCCESS, actor.userId(), "facility",
					facilityId.toString(), Map.of()));
		}
		return registry.get(facilityId);
	}

	/** The history is visible to the facility's administrators and to verification officers. */
	@Transactional(value = "facilitiesTx", readOnly = true)
	public List<ChangeView> changes(UUID facilityId) {
		Actor actor = CurrentActor.require();
		boolean admin = repository.findActiveMemberRole(facilityId, actor.userId())
				.filter(r -> AccessMatrix.facilityRoleHolds(r.name(), Permission.FACILITY_STAFF_MANAGE)).isPresent();
		if (!admin && !actor.can(Permission.FACILITY_VERIFY)) {
			throw new NotFound("Facility not found.");
		}
		repository.findFacility(facilityId).orElseThrow(() -> new NotFound("Facility not found."));
		return repository.findChanges(facilityId, MAX_HISTORY).stream()
				.map(e -> new ChangeView(e.changedBy(), e.changedAt(), e.field(), e.oldValue(), e.newValue())).toList();
	}

	// ---- branches ----

	@Transactional("facilitiesTx")
	public BranchView addBranch(UUID facilityId, BranchCommand c) {
		Actor actor = CurrentActor.require();
		editableFacility(facilityId);
		if (repository.countBranches(facilityId) >= MAX_BRANCHES) {
			throw new RuleViolation("The facility has the most branches it can hold.");
		}
		Branch branch = new Branch(UUID.randomUUID(), facilityId, FacilityRegistryService.text(c.name(), 2, 120),
				FacilityRegistryService.text(c.addressText(), 5, 240), new GeoPoint(c.latitude(), c.longitude()),
				"ACTIVE");
		repository.insertBranch(branch);
		repository.insertChange(facilityId,
				new ChangeEvent(actor.userId(), Instant.now(), "BRANCH_ADDED", null, clip(branch.name())));
		audit.record(AuditEntry.of("FACILITY_BRANCH_ADDED", AuditOutcome.SUCCESS, actor.userId(), "facility",
				facilityId.toString(), Map.of()));
		return view(branch);
	}

	/** Members see the branches of their facility; everyone else gets "not found". */
	@Transactional(value = "facilitiesTx", readOnly = true)
	public List<BranchView> branches(UUID facilityId) {
		Actor actor = CurrentActor.require();
		if (repository.findActiveMemberRole(facilityId, actor.userId()).isEmpty()
				&& !actor.can(Permission.FACILITY_VERIFY)) {
			throw new NotFound("Facility not found.");
		}
		return repository.findBranches(facilityId).stream().map(FacilityProfileService::view).toList();
	}

	@Transactional("facilitiesTx")
	public BranchView closeBranch(UUID facilityId, UUID branchId) {
		Actor actor = CurrentActor.require();
		requireAdmin(facilityId);
		Branch branch = repository.findBranch(facilityId, branchId).orElseThrow(() -> new NotFound("Branch not found."));
		if (!repository.closeBranch(facilityId, branchId, Instant.now())) {
			throw new Conflict("The branch is already closed.");
		}
		repository.insertChange(facilityId,
				new ChangeEvent(actor.userId(), Instant.now(), "BRANCH_CLOSED", clip(branch.name()), null));
		audit.record(AuditEntry.of("FACILITY_BRANCH_CLOSED", AuditOutcome.SUCCESS, actor.userId(), "facility",
				facilityId.toString(), Map.of()));
		return view(repository.findBranch(facilityId, branchId).orElseThrow());
	}

	// ---- services the facility says it offers ----

	/**
	 * Replaces the whole set of services, so repeating a call changes nothing more. Each family must fit the facility
	 * type and each mode must be one the family allows. These are the facility's own claims, shown as claims in
	 * discovery; nobody has verified them.
	 */
	@Transactional("facilitiesTx")
	public List<ServiceOffer> replaceServices(UUID facilityId, List<ServiceOffer> offers) {
		Actor actor = CurrentActor.require();
		Facility facility = editableFacility(facilityId);
		if (offers == null || offers.size() > ServiceFamily.values().length) {
			throw new RuleViolation("The list of services is not valid.");
		}
		Map<ServiceFamily, Set<ServiceMode>> wanted = new EnumMap<>(ServiceFamily.class);
		for (ServiceOffer offer : offers) {
			ServiceFamily family = parseFamily(offer.family());
			if (wanted.containsKey(family)) {
				throw new RuleViolation("A service family can be listed only once.");
			}
			if (!family.offeredBy(facility.type().name())) {
				throw new RuleViolation("A facility of this type cannot offer " + family.name() + ".");
			}
			if (offer.modes() == null || offer.modes().isEmpty() || offer.modes().size() > ServiceMode.values().length) {
				throw new RuleViolation("Each service needs at least one way of delivering it.");
			}
			Set<ServiceMode> modes = EnumSet.noneOf(ServiceMode.class);
			for (String m : offer.modes()) {
				ServiceMode mode = parseMode(m);
				if (!family.allows(mode)) {
					throw new RuleViolation(family.name() + " cannot be delivered as " + mode.name() + ".");
				}
				modes.add(mode);
			}
			wanted.put(family, modes);
		}
		String before = describeServices(repository.findServices(facilityId));
		repository.replaceServices(facilityId, wanted);
		repository.insertChange(facilityId, new ChangeEvent(actor.userId(), Instant.now(), "SERVICES", clip(before),
				clip(describeServices(wanted))));
		audit.record(AuditEntry.of("FACILITY_SERVICES_REPLACED", AuditOutcome.SUCCESS, actor.userId(), "facility",
				facilityId.toString(), Map.of("families", String.valueOf(wanted.size()))));
		return offersOf(wanted);
	}

	/** Members see their facility's services, and so do verification officers. Everyone else gets "not found". */
	@Transactional(value = "facilitiesTx", readOnly = true)
	public List<ServiceOffer> services(UUID facilityId) {
		Actor actor = CurrentActor.require();
		if (repository.findActiveMemberRole(facilityId, actor.userId()).isEmpty()
				&& !actor.can(Permission.FACILITY_VERIFY)) {
			throw new NotFound("Facility not found.");
		}
		repository.findFacility(facilityId).orElseThrow(() -> new NotFound("Facility not found."));
		return offersOf(repository.findServices(facilityId));
	}

	private static List<ServiceOffer> offersOf(Map<ServiceFamily, Set<ServiceMode>> services) {
		return services.entrySet().stream().sorted(Map.Entry.comparingByKey())
				.map(e -> new ServiceOffer(e.getKey().name(), e.getValue().stream().sorted().map(Enum::name).toList()))
				.toList();
	}

	private static String describeServices(Map<ServiceFamily, Set<ServiceMode>> services) {
		return services.isEmpty() ? "none"
				: services.entrySet().stream().sorted(Map.Entry.comparingByKey())
						.map(e -> e.getKey() + ":" + e.getValue().stream().sorted().map(Enum::name)
								.collect(Collectors.joining("+")))
						.collect(Collectors.joining("; "));
	}

	private static ServiceFamily parseFamily(String value) {
		try {
			return ServiceFamily.valueOf(value == null ? "" : value);
		}
		catch (IllegalArgumentException ex) {
			throw new RuleViolation("The service family is not valid.");
		}
	}

	private static ServiceMode parseMode(String value) {
		try {
			return ServiceMode.valueOf(value == null ? "" : value);
		}
		catch (IllegalArgumentException ex) {
			throw new RuleViolation("The delivery mode is not valid.");
		}
	}

	// ---- helpers ----

	/** The facility, if the caller administers it and it may still be changed. Anyone else gets "not found". */
	private Facility editableFacility(UUID facilityId) {
		requireAdmin(facilityId);
		Facility facility = repository.findFacility(facilityId).orElseThrow(() -> new NotFound("Facility not found."));
		if (facility.status() == FacilityStatus.REJECTED) {
			throw new RuleViolation("A rejected facility cannot be changed.");
		}
		return facility;
	}

	private void requireAdmin(UUID facilityId) {
		MemberRole role = repository.findActiveMemberRole(facilityId, CurrentActor.require().userId()).orElse(null);
		if (role == null || !AccessMatrix.facilityRoleHolds(role.name(), Permission.FACILITY_PROFILE_UPDATE)) {
			throw new NotFound("Facility not found.");
		}
	}

	private static List<OperatingHours> hours(List<HoursInput> input) {
		if (input.size() > 7) {
			throw new RuleViolation("There are at most seven days of opening hours.");
		}
		Set<Integer> days = new HashSet<>();
		try {
			List<OperatingHours> result = input.stream()
					.map(h -> new OperatingHours(h.weekday(), h.opens(), h.closes()))
					.sorted(java.util.Comparator.comparingInt(OperatingHours::weekday)).toList();
			for (OperatingHours h : result) {
				if (!days.add(h.weekday())) {
					throw new RuleViolation("A weekday is listed twice.");
				}
			}
			return result;
		}
		catch (IllegalArgumentException | NullPointerException ex) {
			throw new RuleViolation("The opening hours are not valid.");
		}
	}

	private static String describe(List<OperatingHours> hours) {
		return hours.isEmpty() ? "none"
				: hours.stream().map(h -> h.weekday() + " " + h.opens() + "-" + h.closes())
						.collect(Collectors.joining("; "));
	}

	private static String point(GeoPoint p) {
		return String.format(Locale.ROOT, "%.5f,%.5f", p.latitude(), p.longitude());
	}

	private static String clip(String value) {
		return value == null ? null : value.length() <= 300 ? value : value.substring(0, 300);
	}

	/** Makes a user's text literal for a LIKE pattern, so % and _ cannot widen the search. */
	static String escapeLike(String text) {
		return text.replace("\\", "\\\\").replace("%", "\\%").replace("_", "\\_");
	}

	private static BranchView view(Branch b) {
		return new BranchView(b.id(), b.name(), b.addressText(), b.location().latitude(), b.location().longitude(),
				b.status());
	}

	private static FacilityType parseType(String value) {
		try {
			return FacilityType.valueOf(value);
		}
		catch (IllegalArgumentException ex) {
			throw new RuleViolation("The facility type is not valid.");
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
}
