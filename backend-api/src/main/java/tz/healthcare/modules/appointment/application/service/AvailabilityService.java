package tz.healthcare.modules.appointment.application.service;

import java.time.Clock;
import java.time.Duration;
import java.time.Instant;
import java.util.ArrayList;
import java.util.List;
import java.util.Map;
import java.util.Set;
import java.util.UUID;

import org.springframework.boot.context.properties.EnableConfigurationProperties;
import org.springframework.stereotype.Service;
import org.springframework.transaction.annotation.Transactional;

import tz.healthcare.modules.appointment.application.dto.AppointmentDtos.OpenSlotView;
import tz.healthcare.modules.appointment.application.dto.AppointmentDtos.ProviderSlotView;
import tz.healthcare.modules.appointment.application.dto.AppointmentDtos.PriceView;
import tz.healthcare.modules.appointment.application.dto.AppointmentDtos.PublishCommand;
import tz.healthcare.modules.appointment.application.dto.AppointmentDtos.SlotPage;
import tz.healthcare.modules.appointment.domain.model.Price;
import tz.healthcare.modules.appointment.domain.model.Slot;
import tz.healthcare.modules.appointment.domain.repository.AppointmentRepository;
import tz.healthcare.shared.audit.AuditEntry;
import tz.healthcare.shared.audit.AuditOutcome;
import tz.healthcare.shared.audit.AuditRecorder;
import tz.healthcare.shared.error.DomainExceptions.Conflict;
import tz.healthcare.shared.error.DomainExceptions.NotFound;
import tz.healthcare.shared.error.DomainExceptions.RuleViolation;
import tz.healthcare.shared.model.ServiceFamily;
import tz.healthcare.shared.model.ServiceMode;
import tz.healthcare.shared.ports.FacilityDirectory;
import tz.healthcare.shared.ports.ProfessionalCatalogue;
import tz.healthcare.shared.security.Actor;
import tz.healthcare.shared.security.CurrentActor;
import tz.healthcare.shared.security.Permission;

/**
 * A professional publishes, lists and withdraws bookable slots; a person looking for care lists the open slots of a
 * provider they found. Threat model: docs/security/PHASE3_APPOINTMENTS_THREAT_MODEL.md (D1 to D3, D11).
 */
@Service
@EnableConfigurationProperties(AppointmentProperties.class)
public class AvailabilityService {

	private static final Duration LONGEST_SEARCH = Duration.ofDays(31);
	private static final int MAX_PAGE = 100;
	static final java.util.List<String> EQUIPMENT_MODELS = java.util.List.of("PROVIDER_SUPPLIED", "PATIENT_SUPPLIED",
			"FACILITY_SUPPLIED");

	private final AppointmentRepository repository;
	private final ProviderAccess providers;
	private final FacilityDirectory facilities;
	private final ProfessionalCatalogue catalogue;
	private final AuditRecorder audit;
	private final AppointmentProperties properties;
	private final Clock clock = Clock.systemUTC();

	AvailabilityService(AppointmentRepository repository, ProviderAccess providers, FacilityDirectory facilities,
			ProfessionalCatalogue catalogue, AuditRecorder audit, AppointmentProperties properties) {
		this.repository = repository;
		this.providers = providers;
		this.facilities = facilities;
		this.catalogue = catalogue;
		this.audit = audit;
		this.properties = properties;
	}

	@Transactional("appointmentsTx")
	public List<ProviderSlotView> publish(PublishCommand c) {
		Actor actor = CurrentActor.require();
		var provider = providers.require(actor, Permission.AVAILABILITY_MANAGE, true);
		ServiceFamily family = parse(ServiceFamily.class, c.family(), "service");
		ServiceMode mode = parse(ServiceMode.class, c.mode(), "mode");
		if (c.facilityId() == null || c.startsAt() == null || c.endsAt() == null || c.slotMinutes() == null) {
			throw new RuleViolation("The facility, the period and the slot length are required.");
		}
		String equipment = equipmentFor(mode, c.equipmentModel());
		if (!family.practisedBy(provider.profession())) {
			throw new RuleViolation("Your profession does not offer that service.");
		}
		if (!family.allows(mode)) {
			throw new RuleViolation("That service cannot be given in that mode.");
		}
		// One answer for every reason the facility is unusable, so the reply cannot be used to probe facilities.
		var facility = facilities.verifiedFacility(c.facilityId())
				.filter(f -> facilities.isApprovedAffiliate(f.id(), provider.professionalId()))
				.orElseThrow(() -> new RuleViolation("You cannot publish availability at that facility."));
		if (!facility.services().getOrDefault(family, Set.of()).contains(mode)) {
			throw new RuleViolation("The facility does not offer that service in that mode.");
		}

		Instant now = clock.instant();
		int minutes = c.slotMinutes();
		if (minutes < 10 || minutes > 120) {
			throw new RuleViolation("A slot lasts 10 to 120 minutes.");
		}
		Instant start = c.startsAt();
		Instant end = c.endsAt();
		if (start.isBefore(now.plus(Duration.ofMinutes(properties.minLeadMinutes())))) {
			throw new RuleViolation("Availability must start at least " + properties.minLeadMinutes() + " minutes from now.");
		}
		if (end.isAfter(now.plus(Duration.ofDays(properties.horizonDays())))) {
			throw new RuleViolation("Availability can be published at most " + properties.horizonDays() + " days ahead.");
		}
		long windowSeconds = Duration.between(start, end).toSeconds();
		if (windowSeconds <= 0 || windowSeconds % (minutes * 60L) != 0) {
			throw new RuleViolation("The period must be a whole number of slots.");
		}
		long count = windowSeconds / (minutes * 60L);
		if (count > properties.maxSlotsPerRequest()) {
			throw new RuleViolation("At most " + properties.maxSlotsPerRequest() + " slots can be published at once.");
		}
		if (repository.countOpenFuture(provider.professionalId(), now) + count > properties.maxOpenSlotsPerProvider()) {
			throw new RuleViolation("You have too many open slots.");
		}

		Price price = price(mode, c);
		List<Slot> slots = new ArrayList<>();
		for (int i = 0; i < count; i++) {
			Instant s = start.plus(Duration.ofMinutes((long) i * minutes));
			slots.add(new Slot(UUID.randomUUID(), provider.professionalId(), actor.userId(), facility.id(), family, mode,
					equipment, s, s.plus(Duration.ofMinutes(minutes)), "OPEN", now, price));
		}
		repository.insertSlots(slots);
		audit.record(AuditEntry.of("AVAILABILITY_PUBLISHED", AuditOutcome.SUCCESS, actor.userId(), "slot",
				slots.get(0).id().toString(), Map.of("count", String.valueOf(count), "family", family.name(),
						"mode", mode.name())));
		return slots.stream().map(s -> ProviderSlotView.of(s, false)).toList();
	}

	/** Whole shillings only, each line and the total within the limit; travel and consumables for a home visit only. */
	private static Price price(ServiceMode mode, PublishCommand c) {
		long service = amount(c.serviceAmount(), "service");
		long travel = amount(c.travelAmount(), "travel");
		long consumables = amount(c.consumablesAmount(), "consumables");
		if (mode != ServiceMode.HOME_VISIT && (travel != 0 || consumables != 0)) {
			throw new RuleViolation("Travel and consumables are charged for a home visit only.");
		}
		if (service + travel + consumables > Price.MAX_TOTAL) {
			throw new RuleViolation("The total price is above the limit.");
		}
		return new Price(service, travel, consumables);
	}

	private static long amount(Long value, String what) {
		if (value == null) {
			return 0;
		}
		if (value < 0 || value > Price.MAX_TOTAL) {
			throw new RuleViolation("The " + what + " amount must be a whole number from 0 to " + Price.MAX_TOTAL + ".");
		}
		return value;
	}

	@Transactional(value = "appointmentsTx", readOnly = true)
	public List<ProviderSlotView> mine(Instant from, Instant to, Integer size) {
		var provider = providers.require(CurrentActor.require(), Permission.AVAILABILITY_MANAGE, false);
		Instant now = clock.instant();
		reasonable(from);
		reasonable(to);
		Instant start = from == null ? now : from;
		Instant stop = to == null ? start.plus(Duration.ofDays(14)) : to;
		checkPeriod(start, stop);
		return repository.findProviderSlots(provider.professionalId(), start, stop, page(size)).stream()
				.map(r -> ProviderSlotView.of(r.slot(), r.booked())).toList();
	}

	/** Idempotent: withdrawing a slot that is already withdrawn changes nothing. */
	@Transactional("appointmentsTx")
	public void withdraw(UUID slotId) {
		Actor actor = CurrentActor.require();
		var provider = providers.require(actor, Permission.AVAILABILITY_MANAGE, false);
		// Locked first, so a booking that is in flight finishes before the check below looks for it.
		Slot slot = repository.lockSlot(slotId).filter(s -> s.professionalId().equals(provider.professionalId()))
				.orElseThrow(() -> new NotFound("Slot not found."));
		if ("WITHDRAWN".equals(slot.status())) {
			return;
		}
		if (repository.hasLiveAppointment(slotId)) {
			throw new Conflict("The slot is booked. Cancel the appointment first.");
		}
		if (repository.withdrawSlot(slotId, provider.professionalId())) {
			audit.record(AuditEntry.of("AVAILABILITY_WITHDRAWN", AuditOutcome.SUCCESS, actor.userId(), "slot",
					slotId.toString(), Map.of()));
		}
	}

	/**
	 * The open slots of one provider. A provider who is not verified and current, and a facility that is not verified or
	 * where the provider is not approved, show nothing: hidden is the same as missing.
	 */
	@Transactional(value = "appointmentsTx", readOnly = true)
	public SlotPage openSlots(UUID providerId, UUID facilityId, String mode, Instant from, Instant to, Integer size) {
		ServiceMode wanted = mode == null ? null : parse(ServiceMode.class, mode, "mode");
		var provider = catalogue.findDiscoverable(List.of(providerId), null).stream().findFirst()
				.orElseThrow(() -> new NotFound("Provider not found."));
		Instant now = clock.instant();
		Instant earliest = now.plus(Duration.ofMinutes(properties.minLeadMinutes()));
		reasonable(from);
		reasonable(to);
		Instant start = from == null || from.isBefore(earliest) ? earliest : from;
		Instant stop = to == null ? start.plus(Duration.ofDays(14)) : to;
		checkPeriod(start, stop);
		List<Slot> slots = repository.findOpenSlots(provider.professionalId(), facilityId, wanted, start, stop, page(size));
		Map<UUID, FacilityDirectory.VerifiedFacility> usable = new java.util.HashMap<>();
		for (UUID id : slots.stream().map(Slot::facilityId).distinct().toList()) {
			facilities.verifiedFacility(id).filter(f -> facilities.isApprovedAffiliate(f.id(), provider.professionalId()))
					.ifPresent(f -> usable.put(id, f));
		}
		return new SlotPage(slots.stream().filter(s -> usable.containsKey(s.facilityId()))
				.filter(s -> usable.get(s.facilityId()).services().getOrDefault(s.family(), Set.of()).contains(s.mode()))
				.map(s -> new OpenSlotView(s.id(), s.facilityId(), usable.get(s.facilityId()).name(), s.family().name(),
						s.mode().name(), s.equipmentModel(), s.startsAt(), s.endsAt(), PriceView.of(s.price())))
				.toList());
	}

	/**
	 * Who supplies the equipment and consumables is part of every home visit (PRD section 10) and of nothing else.
	 * Returns the arrangement to store, or null for a visit that takes none.
	 */
	private static String equipmentFor(ServiceMode mode, String requested) {
		if (mode != ServiceMode.HOME_VISIT) {
			if (requested != null) {
				throw new RuleViolation("An equipment arrangement applies to home visits only.");
			}
			return null;
		}
		if (requested == null || !EQUIPMENT_MODELS.contains(requested)) {
			throw new RuleViolation("A home visit must say who supplies the equipment: "
					+ String.join(", ", EQUIPMENT_MODELS) + ".");
		}
		return requested;
	}

	/** Far-off instants are refused before any date arithmetic, so nothing below can overflow. */
	private void reasonable(Instant t) {
		Instant now = clock.instant();
		if (t != null && (t.isBefore(now.minus(Duration.ofDays(730))) || t.isAfter(now.plus(Duration.ofDays(730))))) {
			throw new RuleViolation("The period is out of range.");
		}
	}

	private void checkPeriod(Instant from, Instant to) {
		if (!to.isAfter(from) || Duration.between(from, to).compareTo(LONGEST_SEARCH) > 0) {
			throw new RuleViolation("The period must end after it starts and cover at most 31 days.");
		}
	}

	private static int page(Integer size) {
		if (size == null) {
			return 50;
		}
		if (size < 1 || size > MAX_PAGE) {
			throw new RuleViolation("The page size must be 1 to " + MAX_PAGE + ".");
		}
		return size;
	}

	private static <E extends Enum<E>> E parse(Class<E> type, String value, String what) {
		if (value == null) {
			throw new RuleViolation("The " + what + " is required.");
		}
		try {
			return Enum.valueOf(type, value);
		}
		catch (IllegalArgumentException ex) {
			throw new RuleViolation("The " + what + " is not recognised.");
		}
	}
}
