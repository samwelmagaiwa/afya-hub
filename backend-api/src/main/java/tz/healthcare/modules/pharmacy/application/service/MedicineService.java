package tz.healthcare.modules.pharmacy.application.service;

import java.time.Clock;
import java.time.Duration;
import java.time.Instant;
import java.time.LocalDate;
import java.time.ZoneId;
import java.util.ArrayList;
import java.util.List;
import java.util.Locale;
import java.util.Map;
import java.util.UUID;
import java.util.function.Function;
import java.util.regex.Pattern;
import java.util.stream.Collectors;

import org.springframework.stereotype.Service;
import org.springframework.transaction.annotation.Transactional;

import tz.healthcare.modules.pharmacy.application.dto.MedicineDtos.AvailabilityList;
import tz.healthcare.modules.pharmacy.application.dto.MedicineDtos.AvailabilityView;
import tz.healthcare.modules.pharmacy.application.dto.MedicineDtos.MedicineList;
import tz.healthcare.modules.pharmacy.application.dto.MedicineDtos.MedicineView;
import tz.healthcare.modules.pharmacy.application.dto.MedicineDtos.NewMedicine;
import tz.healthcare.modules.pharmacy.application.dto.MedicineDtos.ReviewMedicineList;
import tz.healthcare.modules.pharmacy.application.dto.MedicineDtos.ReviewMedicineView;
import tz.healthcare.modules.pharmacy.application.dto.MedicineDtos.StockList;
import tz.healthcare.modules.pharmacy.application.dto.MedicineDtos.StockUpdate;
import tz.healthcare.modules.pharmacy.application.dto.MedicineDtos.StockView;
import tz.healthcare.modules.pharmacy.domain.enums.DosageForm;
import tz.healthcare.modules.pharmacy.domain.enums.MedicineStatus;
import tz.healthcare.modules.pharmacy.domain.model.Medicine;
import tz.healthcare.modules.pharmacy.domain.model.StockLine;
import tz.healthcare.modules.pharmacy.domain.repository.MedicineRepository;
import tz.healthcare.shared.audit.AuditEntry;
import tz.healthcare.shared.audit.AuditOutcome;
import tz.healthcare.shared.audit.AuditRecorder;
import tz.healthcare.shared.error.DomainExceptions.Conflict;
import tz.healthcare.shared.error.DomainExceptions.Forbidden;
import tz.healthcare.shared.error.DomainExceptions.NotFound;
import tz.healthcare.shared.error.DomainExceptions.RuleViolation;
import tz.healthcare.shared.model.ServiceFamily;
import tz.healthcare.shared.ports.FacilityDirectory;
import tz.healthcare.shared.ports.FacilityDirectory.FacilityHit;
import tz.healthcare.shared.ports.FacilityDirectory.Filter;
import tz.healthcare.shared.security.AccessMatrix;
import tz.healthcare.shared.security.Actor;
import tz.healthcare.shared.security.CurrentActor;
import tz.healthcare.shared.security.Permission;
import tz.healthcare.shared.validation.PlainText;

/**
 * The medicine catalogue, each pharmacy's stock, and search. A catalogue entry needs two people; controlled and
 * restricted products are never offered; a recalled batch is never offered; old stock statements are not presented as
 * stock. What someone searched for is neither stored nor audited. Threat model: docs/security/PHASE6B_THREAT_MODEL.md.
 */
@Service
public class MedicineService {

	/** After this a pharmacy's statement is shown as old; after {@link #OFFER_LIMIT} it is not offered at all. */
	static final Duration STALE_AFTER = Duration.ofHours(24);
	static final Duration OFFER_LIMIT = Duration.ofDays(7);

	private static final ZoneId ZONE = ZoneId.of("Africa/Dar_es_Salaam");
	private static final Pattern BATCH = Pattern.compile("^[A-Za-z0-9][A-Za-z0-9 ./-]{0,39}$");
	private static final int MAX_RESULTS = 50;
	private static final int MAX_NEARBY = 200;

	private final MedicineRepository repository;
	private final FacilityDirectory facilities;
	private final AuditRecorder audit;
	private final Clock clock = Clock.systemUTC();

	MedicineService(MedicineRepository repository, FacilityDirectory facilities, AuditRecorder audit) {
		this.repository = repository;
		this.facilities = facilities;
		this.audit = audit;
	}

	// ---- reviewers ----

	@Transactional("pharmacyTx")
	public ReviewMedicineView create(NewMedicine c) {
		Actor actor = require(Permission.SERVICE_CATALOGUE_AUTHOR);
		Medicine m = new Medicine(UUID.randomUUID(), text(c.ingredient(), 2, 120, "ingredient"),
				c.brand() == null || c.brand().isBlank() ? null : text(c.brand(), 2, 120, "brand"),
				text(c.strength(), 1, 60, "strength"), dosageForm(c.dosageForm()), range(c.packSize(), 1, 10_000, "pack size"),
				text(c.packUnit(), 1, 24, "pack unit"), c.prescriptionRequired(), c.controlled(), c.restricted(), actor.userId(),
				clock.instant(), MedicineStatus.DRAFT);
		if (!repository.insert(m)) {
			throw new Conflict("This product is already in the catalogue.");
		}
		record("MEDICINE_DRAFT_CREATED", actor, "medicine", m.id(), Map.of());
		return review(m, actor);
	}

	/** Makes a draft usable. The approver must be someone other than the person who added it. */
	@Transactional("pharmacyTx")
	public ReviewMedicineView approve(UUID id) {
		Actor actor = require(Permission.SERVICE_CATALOGUE_APPROVE);
		Medicine m = medicine(id);
		if (m.status() != MedicineStatus.DRAFT) {
			throw new RuleViolation("Only a draft can be approved.");
		}
		if (m.createdBy().equals(actor.userId())) {
			throw new Forbidden("A reviewer cannot approve their own entry.");
		}
		if (!repository.recordEvent(id, "APPROVED", actor.userId(), clock.instant())) {
			throw new Conflict("The entry changed. Reload and try again.");
		}
		record("MEDICINE_APPROVED", actor, "medicine", id, Map.of());
		return review(medicine(id), actor);
	}

	@Transactional("pharmacyTx")
	public ReviewMedicineView withdraw(UUID id) {
		Actor actor = require(Permission.SERVICE_CATALOGUE_APPROVE);
		medicine(id);
		if (!repository.recordEvent(id, "WITHDRAWN", actor.userId(), clock.instant())) {
			throw new RuleViolation("This entry is already withdrawn.");
		}
		record("MEDICINE_WITHDRAWN", actor, "medicine", id, Map.of());
		return review(medicine(id), actor);
	}

	/** Cannot be undone. A repeat is accepted and changes nothing. */
	@Transactional("pharmacyTx")
	public void recall(UUID id, String batchNumber) {
		Actor actor = require(Permission.SERVICE_CATALOGUE_APPROVE);
		medicine(id);
		String batch = batch(batchNumber);
		if (repository.insertRecall(id, batch, actor.userId(), clock.instant())) {
			record("MEDICINE_BATCH_RECALLED", actor, "medicine", id, Map.of());
		}
	}

	@Transactional(value = "pharmacyTx", readOnly = true)
	public ReviewMedicineList listForReview(String status, Integer size) {
		Actor actor = CurrentActor.require();
		if (!actor.can(Permission.SERVICE_CATALOGUE_AUTHOR) && !actor.can(Permission.SERVICE_CATALOGUE_APPROVE)) {
			throw new Forbidden("Access is denied.");
		}
		MedicineStatus wanted = null;
		if (status != null) {
			try {
				wanted = MedicineStatus.valueOf(status);
			}
			catch (IllegalArgumentException e) {
				throw new RuleViolation("The status is not one of the known values.");
			}
		}
		return new ReviewMedicineList(
				repository.list(wanted, size == null ? MAX_RESULTS : size).stream().map(m -> review(m, actor)).toList());
	}

	// ---- a pharmacy's stock ----

	@Transactional("pharmacyTx")
	public StockView setStock(UUID facilityId, StockUpdate c) {
		Actor actor = stockKeeper(facilityId);
		Medicine m = repository.find(c.medicineId()).filter(Medicine::listable)
				.orElseThrow(() -> new RuleViolation("This medicine cannot be stocked."));
		String batch = batch(c.batchNumber());
		if (repository.isRecalled(m.id(), batch)) {
			throw new RuleViolation("This batch is under recall. Do not sell it.");
		}
		LocalDate today = LocalDate.now(ZONE);
		if (c.expiryDate() == null || c.expiryDate().isBefore(today) || c.expiryDate().isAfter(today.plusYears(20))) {
			throw new RuleViolation("The expiry date must be today or later, and within 20 years.");
		}
		Instant now = clock.instant();
		StockLine line = new StockLine(facilityId, m.id(), batch, c.expiryDate(), range(c.quantity(), 0, 1_000_000, "quantity"),
				range(c.unitPriceTzs(), 1, 100_000_000, "price"), actor.userId(), now);
		repository.saveStock(line);
		record("PHARMACY_STOCK_SET", actor, "facility", facilityId,
				Map.of("medicineId", m.id().toString(), "quantity", String.valueOf(line.quantity())));
		return stockView(line, m, false, now, today);
	}

	@Transactional(value = "pharmacyTx", readOnly = true)
	public StockList stock(UUID facilityId, Integer size) {
		stockKeeper(facilityId);
		Instant now = clock.instant();
		LocalDate today = LocalDate.now(ZONE);
		return new StockList(repository.stockOf(facilityId, size == null ? 100 : size).stream()
				.map(r -> stockView(r.line(), r.medicine(), r.recalled(), now, today)).toList());
	}

	// ---- search (not audited, not stored) ----

	@Transactional(value = "pharmacyTx", readOnly = true)
	public MedicineList search(String q, Integer size) {
		CurrentActor.require();
		// Refuses control characters, which the database cannot take, before anything is asked of it.
		String text = PlainText.check(q == null ? "" : q.strip());
		if (text.length() < 3 || text.length() > 60) {
			throw new RuleViolation("Search needs 3 to 60 characters.");
		}
		String like = text.toLowerCase(Locale.ROOT).replace("\\", "\\\\").replace("%", "\\%").replace("_", "\\_");
		return new MedicineList(
				repository.search(like, size == null ? 20 : size).stream().map(MedicineService::view).toList());
	}

	/** Verified pharmacies near the point that say they have it, nearest first. */
	@Transactional(value = "pharmacyTx", readOnly = true)
	public AvailabilityList availability(UUID medicineId, double latitude, double longitude, Integer radiusKm) {
		CurrentActor.require();
		Medicine m = repository.find(medicineId).filter(Medicine::listable)
				.orElseThrow(() -> new NotFound("Medicine not found."));
		int radius = range(radiusKm == null ? 10 : radiusKm, 1, 50, "radius");
		Map<UUID, FacilityHit> near = facilities
				.findVerifiedNear(latitude, longitude, radius * 1000,
						new Filter(ServiceFamily.PHARMACY, null, null, null, false), MAX_NEARBY)
				.stream().collect(Collectors.toMap(FacilityHit::id, Function.identity()));
		Instant now = clock.instant();
		List<AvailabilityView> items = new ArrayList<>();
		for (var offer : repository.offers(medicineId, near.keySet(), LocalDate.now(ZONE), now.minus(OFFER_LIMIT))) {
			FacilityHit f = near.get(offer.facilityId());
			items.add(new AvailabilityView(f.id(), f.name(), f.addressText(), Math.round(f.distanceMeters() / 100.0) / 10.0,
					f.openNow(), offer.unitPriceTzs(), offer.verifiedAt(), stale(offer.verifiedAt(), now)));
		}
		items.sort(java.util.Comparator.comparingDouble(AvailabilityView::distanceKm)
				.thenComparing(AvailabilityView::facilityId));
		return new AvailabilityList(view(m), items.stream().limit(MAX_RESULTS).toList());
	}

	// ---- rules ----

	/** An active member of this verified pharmacy whose role may update stock. Anyone else learns nothing. */
	private Actor stockKeeper(UUID facilityId) {
		Actor actor = CurrentActor.require();
		boolean allowed = facilities.activeMemberRole(facilityId, actor.userId())
				.map(role -> AccessMatrix.of("FACILITY:" + role).contains(Permission.FACILITY_STOCK_UPDATE)).orElse(false)
				&& facilities.verifiedFacility(facilityId).filter(f -> f.services().containsKey(ServiceFamily.PHARMACY))
						.isPresent();
		if (!allowed) {
			throw new NotFound("Pharmacy not found.");
		}
		return actor;
	}

	private Medicine medicine(UUID id) {
		return repository.find(id).orElseThrow(() -> new NotFound("Medicine not found."));
	}

	private static Actor require(Permission permission) {
		Actor actor = CurrentActor.require();
		if (!actor.can(permission)) {
			throw new Forbidden("Access is denied.");
		}
		return actor;
	}

	/** Batch numbers are compared without regard to case. */
	static String batch(String value) {
		String text = value == null ? "" : value.strip();
		if (!BATCH.matcher(text).matches()) {
			throw new RuleViolation("The batch number may hold letters, digits, spaces and . / - only.");
		}
		return text.toUpperCase(Locale.ROOT);
	}

	private static String text(String value, int min, int max, String what) {
		if (value == null || value.isBlank()) {
			throw new RuleViolation("The " + what + " is required.");
		}
		String checked = PlainText.check(value.strip());
		if (checked.length() < min || checked.length() > max) {
			throw new RuleViolation("The " + what + " has the wrong length.");
		}
		return checked;
	}

	private static int range(int value, int min, int max, String what) {
		if (value < min || value > max) {
			throw new RuleViolation("The " + what + " is out of range.");
		}
		return value;
	}

	private static DosageForm dosageForm(String value) {
		try {
			return DosageForm.valueOf(value);
		}
		catch (IllegalArgumentException | NullPointerException e) {
			throw new RuleViolation("The dosage form is not one of the known values.");
		}
	}

	private void record(String action, Actor actor, String targetType, UUID target, Map<String, String> detail) {
		audit.record(AuditEntry.of(action, AuditOutcome.SUCCESS, actor.userId(), targetType, target.toString(), detail));
	}

	private static boolean stale(Instant confirmed, Instant now) {
		return confirmed.isBefore(now.minus(STALE_AFTER));
	}

	private static MedicineView view(Medicine m) {
		return new MedicineView(m.id(), m.ingredient(), m.brand(), m.strength(), m.dosageForm().name(), m.packSize(),
				m.packUnit(), m.prescriptionRequired());
	}

	private static ReviewMedicineView review(Medicine m, Actor actor) {
		return new ReviewMedicineView(m.id(), m.ingredient(), m.brand(), m.strength(), m.dosageForm().name(), m.packSize(),
				m.packUnit(), m.prescriptionRequired(), m.controlled(), m.restricted(), m.status().name(), m.createdAt(),
				m.createdBy().equals(actor.userId()));
	}

	private static StockView stockView(StockLine s, Medicine m, boolean recalled, Instant now, LocalDate today) {
		return new StockView(view(m), s.batchNumber(), s.expiryDate(), s.quantity(), s.unitPriceTzs(), s.verifiedAt(),
				recalled, m.status() == MedicineStatus.WITHDRAWN, s.expiryDate().isBefore(today), stale(s.verifiedAt(), now));
	}
}
