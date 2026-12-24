package tz.healthcare.modules.pharmacy.application.service;

import java.time.Clock;
import java.time.Duration;
import java.time.Instant;
import java.time.LocalDate;
import java.time.ZoneId;
import java.util.ArrayList;
import java.util.HashMap;
import java.util.HashSet;
import java.util.List;
import java.util.Locale;
import java.util.Map;
import java.util.Optional;
import java.util.Set;
import java.util.UUID;
import java.util.regex.Pattern;

import org.springframework.stereotype.Service;
import org.springframework.transaction.annotation.Transactional;

import tools.jackson.core.type.TypeReference;
import tools.jackson.databind.json.JsonMapper;

import tz.healthcare.modules.pharmacy.application.dto.PharmacyDtos.DispenseCommand;
import tz.healthcare.modules.pharmacy.application.dto.PharmacyDtos.PharmacyList;
import tz.healthcare.modules.pharmacy.application.dto.PharmacyDtos.PharmacyRef;
import tz.healthcare.modules.pharmacy.application.dto.PharmacyDtos.DispensedLine;
import tz.healthcare.modules.pharmacy.application.dto.PharmacyDtos.DispensingView;
import tz.healthcare.modules.pharmacy.application.dto.PharmacyDtos.PharmacyItem;
import tz.healthcare.modules.pharmacy.application.dto.PharmacyDtos.PharmacyShareView;
import tz.healthcare.modules.pharmacy.application.dto.PharmacyDtos.Queue;
import tz.healthcare.modules.pharmacy.application.dto.PharmacyDtos.QueueEntry;
import tz.healthcare.modules.pharmacy.application.dto.PharmacyDtos.ShareList;
import tz.healthcare.modules.pharmacy.application.dto.PharmacyDtos.ShareView;
import tz.healthcare.modules.pharmacy.domain.enums.RejectionReason;
import tz.healthcare.modules.pharmacy.domain.enums.ShareOutcome;
import tz.healthcare.modules.pharmacy.domain.enums.ShareStatus;
import tz.healthcare.modules.pharmacy.domain.model.Dispensing;
import tz.healthcare.modules.pharmacy.domain.model.PrescriptionShare;
import tz.healthcare.modules.pharmacy.domain.repository.MedicineRepository;
import tz.healthcare.modules.pharmacy.domain.repository.PharmacyRepository;
import tz.healthcare.shared.audit.AuditEntry;
import tz.healthcare.shared.audit.AuditOutcome;
import tz.healthcare.shared.audit.AuditRecorder;
import tz.healthcare.shared.crypto.FieldCipher;
import tz.healthcare.shared.error.DomainExceptions.Conflict;
import tz.healthcare.shared.error.DomainExceptions.Forbidden;
import tz.healthcare.shared.error.DomainExceptions.NotFound;
import tz.healthcare.shared.error.DomainExceptions.RuleViolation;
import tz.healthcare.shared.idempotency.IdempotencyKey;
import tz.healthcare.shared.model.ServiceFamily;
import tz.healthcare.shared.ports.FacilityDirectory;
import tz.healthcare.shared.ports.FacilityDirectory.VerifiedFacility;
import tz.healthcare.shared.ports.PatientDirectory;
import tz.healthcare.shared.ports.PatientDirectory.PatientRef;
import tz.healthcare.shared.ports.PrescriptionDirectory;
import tz.healthcare.shared.ports.PrescriptionDirectory.Line;
import tz.healthcare.shared.ports.PrescriptionDirectory.PrescriptionRef;
import tz.healthcare.shared.ports.ProfessionalCatalogue;
import tz.healthcare.shared.ports.ProfessionalDirectory;
import tz.healthcare.shared.security.AccessMatrix;
import tz.healthcare.shared.security.Actor;
import tz.healthcare.shared.security.CurrentActor;
import tz.healthcare.shared.security.Permission;

/**
 * Dispensing against a digital prescription. The patient shares one active prescription with one verified pharmacy; a
 * verified pharmacist approved there records what was handed over, or turns it away. Never more than was prescribed,
 * across every pharmacy. Threat model: docs/security/PHASE6A_THREAT_MODEL.md.
 */
@Service
public class PharmacyService {

	private static final JsonMapper JSON = JsonMapper.builder().build();
	private static final Pattern BATCH = Pattern.compile("^[A-Za-z0-9][A-Za-z0-9 ./-]{0,39}$");
	private static final Duration SHARE_LIFETIME = Duration.ofDays(7);
	private static final ZoneId ZONE = ZoneId.of("Africa/Dar_es_Salaam");
	private static final int MAX_LINES = 10;
	private static final int MAX_PAGE = 100;
	private static final int DEFAULT_PAGE = 50;

	private final PharmacyRepository repository;
	private final MedicineRepository medicines;
	private final PrescriptionDirectory prescriptions;
	private final ProfessionalDirectory professionals;
	private final ProfessionalCatalogue catalogue;
	private final FacilityDirectory facilities;
	private final PatientDirectory patients;
	private final AuditRecorder audit;
	private final FieldCipher cipher;
	private final Clock clock = Clock.systemUTC();

	PharmacyService(PharmacyRepository repository, MedicineRepository medicines, PrescriptionDirectory prescriptions, ProfessionalDirectory professionals,
			ProfessionalCatalogue catalogue, FacilityDirectory facilities, PatientDirectory patients, AuditRecorder audit,
			FieldCipher cipher) {
		this.repository = repository;
		this.medicines = medicines;
		this.prescriptions = prescriptions;
		this.professionals = professionals;
		this.catalogue = catalogue;
		this.facilities = facilities;
		this.patients = patients;
		this.audit = audit;
		this.cipher = cipher;
	}

	// ---- the patient ----

	@Transactional("pharmacyTx")
	public ShareView share(UUID prescriptionId, UUID facilityId) {
		Actor actor = CurrentActor.require();
		PatientRef me = patient(actor);
		// Whether it is the caller's is decided before anything else, so another person's id reveals nothing.
		prescriptions.find(prescriptionId).filter(p -> mayActFor(me, p.patientId(), p.subjectId()))
				.orElseThrow(() -> new NotFound("Prescription not found."));
		if (pharmacy(facilityId).isEmpty()) {
			throw new RuleViolation("That pharmacy cannot receive prescriptions.");
		}
		repository.lockPrescription(prescriptionId);
		PrescriptionRef prescription = prescriptions.find(prescriptionId)
				.orElseThrow(() -> new NotFound("Prescription not found."));
		if (!prescription.active()) {
			throw new RuleViolation("Only an active prescription can be shared.");
		}
		List<Dispensing> done = repository.dispensingsOfPrescription(prescriptionId);
		if (complete(prescription, totals(done))) {
			throw new RuleViolation("Everything on this prescription has already been dispensed.");
		}
		Instant now = clock.instant();
		boolean alreadyOpen = repository.sharesOfPrescription(prescriptionId).stream()
				.anyMatch(s -> status(s, prescription, done, now).open());
		if (alreadyOpen) {
			throw new Conflict("This prescription is already shared with a pharmacy. Withdraw that share first.");
		}
		Instant expires = now.plus(SHARE_LIFETIME);
		if (prescription.expiresAt().isBefore(expires)) {
			expires = prescription.expiresAt();
		}
		PrescriptionShare share = new PrescriptionShare(UUID.randomUUID(), prescriptionId, prescription.patientId(),
				prescription.subjectId(), prescription.subjectPublicId(), facilityId, actor.userId(), now, expires, null, null);
		repository.insertShare(share);
		audit.record(AuditEntry.of("PRESCRIPTION_SHARED", AuditOutcome.SUCCESS, actor.userId(), "pharmacyShare",
				share.id().toString(), Map.of("facility", facilityId.toString())));
		return patientView(share, prescription, done, now);
	}

	@Transactional("pharmacyTx")
	public ShareView revoke(UUID shareId) {
		Actor actor = CurrentActor.require();
		PatientRef me = patient(actor);
		PrescriptionShare found = repository.findShare(shareId)
				.filter(s -> mayActFor(me, s.patientId(), s.subjectId())).orElseThrow(PharmacyService::notFoundShare);
		repository.lockPrescription(found.prescriptionId());
		PrescriptionShare share = repository.findShare(shareId).orElseThrow(PharmacyService::notFoundShare);
		PrescriptionRef prescription = prescription(share);
		List<Dispensing> done = repository.dispensingsOfPrescription(share.prescriptionId());
		Instant now = clock.instant();
		if (!status(share, prescription, done, now).open()
				|| !repository.insertClosure(shareId, ShareOutcome.REVOKED, null, actor.userId(), now)) {
			throw new RuleViolation("This share is no longer open.");
		}
		audit.record(AuditEntry.of("PRESCRIPTION_SHARE_REVOKED", AuditOutcome.SUCCESS, actor.userId(), "pharmacyShare",
				shareId.toString(), Map.of()));
		return patientView(repository.findShare(shareId).orElseThrow(PharmacyService::notFoundShare), prescription, done, now);
	}

	@Transactional(value = "pharmacyTx", readOnly = true)
	public ShareList mine(Integer size) {
		Actor actor = CurrentActor.require();
		PatientRef me = patient(actor);
		Instant now = clock.instant();
		List<ShareView> items = repository.sharesOfPatient(me.patientId(), page(size)).stream()
				.filter(s -> mayActFor(me, s.patientId(), s.subjectId()))
				.map(s -> patientView(s, prescription(s), repository.dispensingsOfPrescription(s.prescriptionId()), now))
				.toList();
		audit.record(AuditEntry.of("PHARMACY_SHARE_LIST_READ", AuditOutcome.SUCCESS, actor.userId(), "pharmacyShare", null,
				Map.of("count", String.valueOf(items.size()))));
		return new ShareList(items);
	}

	// ---- the pharmacist ----

	@Transactional(value = "pharmacyTx", readOnly = true)
	public PharmacyList myPharmacies() {
		Actor actor = CurrentActor.require();
		Pharmacist pharmacist = pharmacist(actor);
		return new PharmacyList(facilities.approvedFacilitiesOf(pharmacist.professionalId()).stream()
				.filter(f -> f.services().containsKey(ServiceFamily.PHARMACY))
				.map(f -> new PharmacyRef(f.id(), f.name(), f.addressText())).toList());
	}

	@Transactional(value = "pharmacyTx", readOnly = true)
	public Queue queue(UUID facilityId, Integer size) {
		Actor actor = CurrentActor.require();
		Pharmacist pharmacist = pharmacist(actor);
		if (!worksAt(pharmacist, facilityId)) {
			throw new NotFound("Pharmacy not found.");
		}
		int limit = page(size);
		Instant now = clock.instant();
		List<QueueEntry> items = new ArrayList<>();
		for (PrescriptionShare s : repository.unclosedSharesOfFacility(facilityId, now, limit)) {
			PrescriptionRef p = prescription(s);
			ShareStatus status = status(s, p, repository.dispensingsOfPrescription(s.prescriptionId()), now);
			if (status.open()) {
				items.add(new QueueEntry(s.id(), status.name(), s.subjectPublicId(), p.prescriberName(), p.professionCode(),
						s.sharedAt(), s.expiresAt(), p.lines().size()));
			}
		}
		audit.record(AuditEntry.of("PHARMACY_QUEUE_READ", AuditOutcome.SUCCESS, actor.userId(), "facility",
				facilityId.toString(), Map.of("count", String.valueOf(items.size()))));
		return new Queue(items);
	}

	@Transactional(value = "pharmacyTx", readOnly = true)
	public PharmacyShareView open(UUID shareId) {
		Actor actor = CurrentActor.require();
		Pharmacist pharmacist = pharmacist(actor);
		PrescriptionShare share = shareAtMyPharmacy(pharmacist, shareId);
		PrescriptionRef prescription = prescription(share);
		List<Dispensing> done = repository.dispensingsOfPrescription(share.prescriptionId());
		Instant now = clock.instant();
		// A closed share is only readable by a pharmacy that dispensed under it: that is its own record.
		if (!status(share, prescription, done, now).open() && done.stream().noneMatch(d -> d.shareId().equals(shareId))) {
			throw notFoundShare();
		}
		// The entry is written before the content is returned; if it cannot be written the read fails.
		audit.record(AuditEntry.of("PHARMACY_PRESCRIPTION_READ", AuditOutcome.SUCCESS, actor.userId(), "pharmacyShare",
				shareId.toString(), Map.of("facility", share.facilityId().toString())));
		return pharmacyView(share, prescription, done, now);
	}

	/** Records a hand-over. The Idempotency-Key is required: a double tap must not dispense twice. */
	@Transactional("pharmacyTx")
	public PharmacyShareView dispense(UUID shareId, DispenseCommand c, String idempotencyKey) {
		Actor actor = CurrentActor.require();
		Pharmacist pharmacist = pharmacist(actor);
		String key = IdempotencyKey.validate(idempotencyKey);
		if (key == null) {
			throw new RuleViolation("An Idempotency-Key header is required.");
		}
		PrescriptionShare found = shareAtMyPharmacy(pharmacist, shareId);
		if (found.sharedByUser().equals(actor.userId())) {
			throw new RuleViolation("A pharmacist cannot dispense a prescription they shared themselves.");
		}
		List<DispensedLine> lines = checkedShape(c);
		String linesJson = JSON.writeValueAsString(lines);
		String requestHash = cipher.blindIndex("pharmacy.dispense|" + shareId + "|" + c.counselled() + "|" + linesJson);

		repository.lockPrescription(found.prescriptionId());
		PrescriptionShare share = repository.findShare(shareId).orElseThrow(PharmacyService::notFoundShare);
		PrescriptionRef prescription = prescription(share);
		List<Dispensing> done = repository.dispensingsOfPrescription(share.prescriptionId());
		Instant now = clock.instant();
		var prior = repository.findIdempotent(actor.userId(), key);
		if (prior.isPresent()) {
			IdempotencyKey.requireSameRequest(prior.get(), requestHash);
			return pharmacyView(share, prescription, done, now);
		}
		if (!status(share, prescription, done, now).open()) {
			throw new RuleViolation("This share is no longer open.");
		}
		// A prescription line is free text, so a recall is matched on the batch number alone (PHASE6B D7).
		if (medicines.anyRecalled(lines.stream().map(l -> l.batchNumber().strip().toUpperCase(Locale.ROOT)).toList())) {
			throw new RuleViolation("A batch number here is under recall. Do not hand it over until it is checked.");
		}
		Map<Integer, Integer> totals = totals(done);
		for (DispensedLine l : lines) {
			if (l.line() > prescription.lines().size()) {
				throw new RuleViolation("A line is not on the prescription.");
			}
			Line prescribed = prescription.lines().get(l.line() - 1);
			if (totals.getOrDefault(l.line(), 0) + l.quantity() > prescribed.quantity()) {
				throw new RuleViolation("A quantity is more than what remains on the prescription.");
			}
			totals.merge(l.line(), l.quantity(), Integer::sum);
		}
		UUID id = UUID.randomUUID();
		Dispensing dispensing = new Dispensing(id, shareId, share.prescriptionId(), share.facilityId(),
				pharmacist.professionalId(), pharmacist.displayName(), cipher.encrypt(linesJson, context(id)), c.counselled(), now);
		repository.insertDispensing(dispensing);
		boolean complete = complete(prescription, totals);
		if (complete) {
			repository.insertClosure(shareId, ShareOutcome.DISPENSED, null, actor.userId(), now);
		}
		repository.storeIdempotent(actor.userId(), key, requestHash, id, now);
		audit.record(AuditEntry.of("PRESCRIPTION_DISPENSED", AuditOutcome.SUCCESS, actor.userId(), "pharmacyShare",
				shareId.toString(), Map.of("facility", share.facilityId().toString(), "lines", String.valueOf(lines.size()),
						"complete", String.valueOf(complete))));
		return pharmacyView(repository.findShare(shareId).orElseThrow(PharmacyService::notFoundShare), prescription,
				repository.dispensingsOfPrescription(share.prescriptionId()), now);
	}

	@Transactional("pharmacyTx")
	public PharmacyShareView reject(UUID shareId, String reason) {
		Actor actor = CurrentActor.require();
		Pharmacist pharmacist = pharmacist(actor);
		PrescriptionShare found = shareAtMyPharmacy(pharmacist, shareId);
		RejectionReason code = reason(reason);
		repository.lockPrescription(found.prescriptionId());
		PrescriptionShare share = repository.findShare(shareId).orElseThrow(PharmacyService::notFoundShare);
		PrescriptionRef prescription = prescription(share);
		List<Dispensing> done = repository.dispensingsOfPrescription(share.prescriptionId());
		Instant now = clock.instant();
		if (!status(share, prescription, done, now).open()
				|| !repository.insertClosure(shareId, ShareOutcome.REJECTED, code, actor.userId(), now)) {
			throw new RuleViolation("This share is no longer open.");
		}
		audit.record(AuditEntry.of("PRESCRIPTION_SHARE_REJECTED", AuditOutcome.SUCCESS, actor.userId(), "pharmacyShare",
				shareId.toString(), Map.of("reason", code.name())));
		// Only the state is returned after a rejection: the pharmacy no longer needs what was prescribed.
		PrescriptionShare closed = repository.findShare(shareId).orElseThrow(PharmacyService::notFoundShare);
		return new PharmacyShareView(closed.id(), ShareStatus.REJECTED.name(), closed.subjectPublicId(),
				prescription.prescriberName(), prescription.professionCode(), prescription.issuedAt(), prescription.expiresAt(),
				closed.expiresAt(), List.of(), own(closed.facilityId(), done));
	}

	// ---- rules ----

	/** True for a verified pharmacist approved at this verified pharmacy; false for everyone else. */
	boolean isPharmacistAt(Actor actor, UUID facilityId) {
		try {
			return worksAt(pharmacist(actor), facilityId);
		}
		catch (Forbidden e) {
			return false;
		}
	}

	private record Pharmacist(UUID professionalId, String displayName) {
	}

	private PatientRef patient(Actor actor) {
		if (!AccessMatrix.of("PATIENT").contains(Permission.PRESCRIPTION_SHARE_OWN)) {
			throw denied();
		}
		return patients.findByUser(actor.userId()).orElseThrow(PharmacyService::denied);
	}

	/** The caller booked the visit, for themselves or for a dependant they still represent. */
	private boolean mayActFor(PatientRef me, UUID patientId, UUID subjectId) {
		return patientId.equals(me.patientId())
				&& (subjectId.equals(me.patientId()) || patients.findDependant(me.patientId(), subjectId).isPresent());
	}

	/** A verified, current professional whose profession may dispense. The answer never says which test failed. */
	private Pharmacist pharmacist(Actor actor) {
		var ref = professionals.findByUser(actor.userId()).orElseThrow(PharmacyService::denied);
		var current = catalogue.findDiscoverable(List.of(ref.professionalId()), null).stream().findFirst()
				.orElseThrow(PharmacyService::denied);
		var rights = AccessMatrix.of("PROFESSION:" + current.professionCode());
		if (!rights.contains(Permission.DISPENSE) || !rights.contains(Permission.PRESCRIPTION_READ_FOR_DISPENSING)) {
			throw denied();
		}
		return new Pharmacist(current.professionalId(), current.displayName());
	}

	/** The facility is verified now and says it runs a pharmacy. */
	private Optional<VerifiedFacility> pharmacy(UUID facilityId) {
		return facilities.verifiedFacility(facilityId).filter(f -> f.services().containsKey(ServiceFamily.PHARMACY));
	}

	private boolean worksAt(Pharmacist pharmacist, UUID facilityId) {
		return pharmacy(facilityId).isPresent() && facilities.isApprovedAffiliate(facilityId, pharmacist.professionalId());
	}

	private PrescriptionShare shareAtMyPharmacy(Pharmacist pharmacist, UUID shareId) {
		return repository.findShare(shareId).filter(s -> worksAt(pharmacist, s.facilityId()))
				.orElseThrow(PharmacyService::notFoundShare);
	}

	private PrescriptionRef prescription(PrescriptionShare share) {
		return prescriptions.find(share.prescriptionId()).orElseThrow(PharmacyService::notFoundShare);
	}

	private static List<DispensedLine> checkedShape(DispenseCommand c) {
		if (c == null || c.lines() == null || c.lines().isEmpty() || c.lines().size() > MAX_LINES) {
			throw new RuleViolation("A dispensing has 1 to " + MAX_LINES + " lines.");
		}
		if (!c.confirmsPrescriptionReviewed()) {
			throw new RuleViolation("Confirm that you reviewed the prescription.");
		}
		LocalDate today = LocalDate.now(ZONE);
		Set<Integer> seen = new HashSet<>();
		List<DispensedLine> out = new ArrayList<>();
		for (DispensedLine l : c.lines()) {
			if (l == null || l.line() < 1 || l.line() > MAX_LINES || !seen.add(l.line())) {
				throw new RuleViolation("Each line of the prescription is named once, by its number.");
			}
			if (l.quantity() < 1 || l.quantity() > 1000) {
				throw new RuleViolation("A quantity is out of range.");
			}
			String batch = l.batchNumber() == null ? "" : l.batchNumber().strip();
			if (!BATCH.matcher(batch).matches()) {
				throw new RuleViolation("A batch number has letters, digits, spaces, '.', '/' or '-' only.");
			}
			if (l.expiryDate() == null || l.expiryDate().isBefore(today)) {
				throw new RuleViolation("An expired medicine cannot be dispensed.");
			}
			out.add(new DispensedLine(l.line(), l.quantity(), batch, l.expiryDate()));
		}
		return out;
	}

	private static ShareStatus status(PrescriptionShare s, PrescriptionRef p, List<Dispensing> done, Instant now) {
		if (s.outcome() != null) {
			return switch (s.outcome()) {
				case REVOKED -> ShareStatus.REVOKED;
				case REJECTED -> ShareStatus.REJECTED;
				case DISPENSED -> ShareStatus.DISPENSED;
			};
		}
		if (!now.isBefore(s.expiresAt())) {
			return ShareStatus.EXPIRED;
		}
		if (!p.active()) {
			return ShareStatus.PRESCRIPTION_ENDED;
		}
		return done.stream().anyMatch(d -> d.shareId().equals(s.id())) ? ShareStatus.PARTLY_DISPENSED : ShareStatus.WAITING;
	}

	/** Quantity handed over per line, by every pharmacy. */
	private Map<Integer, Integer> totals(List<Dispensing> done) {
		Map<Integer, Integer> totals = new HashMap<>();
		for (Dispensing d : done) {
			for (DispensedLine l : lines(d)) {
				totals.merge(l.line(), l.quantity(), Integer::sum);
			}
		}
		return totals;
	}

	private static boolean complete(PrescriptionRef p, Map<Integer, Integer> totals) {
		for (int i = 0; i < p.lines().size(); i++) {
			if (totals.getOrDefault(i + 1, 0) < p.lines().get(i).quantity()) {
				return false;
			}
		}
		return true;
	}

	private List<DispensedLine> lines(Dispensing d) {
		return JSON.readValue(cipher.decrypt(d.linesEnc(), context(d.id())), new TypeReference<List<DispensedLine>>() {
		});
	}

	private DispensingView view(Dispensing d) {
		return new DispensingView(d.id(), d.dispensedAt(), d.pharmacistName(), d.counselled(), lines(d));
	}

	private List<DispensingView> own(UUID facilityId, List<Dispensing> done) {
		return done.stream().filter(d -> d.facilityId().equals(facilityId)).map(this::view).toList();
	}

	private ShareView patientView(PrescriptionShare s, PrescriptionRef p, List<Dispensing> done, Instant now) {
		String name = facilities.verifiedFacility(s.facilityId()).map(VerifiedFacility::name).orElse(null);
		return new ShareView(s.id(), s.prescriptionId(), s.facilityId(), name, status(s, p, done, now).name(), s.sharedAt(),
				s.expiresAt(), s.reason() == null ? null : s.reason().name(),
				done.stream().filter(d -> d.shareId().equals(s.id())).map(this::view).toList());
	}

	private PharmacyShareView pharmacyView(PrescriptionShare s, PrescriptionRef p, List<Dispensing> done, Instant now) {
		Map<Integer, Integer> totals = totals(done);
		List<PharmacyItem> items = new ArrayList<>();
		for (int i = 0; i < p.lines().size(); i++) {
			Line l = p.lines().get(i);
			int given = totals.getOrDefault(i + 1, 0);
			items.add(new PharmacyItem(i + 1, l.medicine(), l.strength(), l.form(), l.route(), l.dose(), l.frequency(),
					l.durationDays(), l.quantity(), l.quantityUnit(), l.instructions(), given, l.quantity() - given));
		}
		return new PharmacyShareView(s.id(), status(s, p, done, now).name(), s.subjectPublicId(), p.prescriberName(),
				p.professionCode(), p.issuedAt(), p.expiresAt(), s.expiresAt(), items, own(s.facilityId(), done));
	}

	private static int page(Integer size) {
		int limit = size == null ? DEFAULT_PAGE : size;
		if (limit < 1 || limit > MAX_PAGE) {
			throw new RuleViolation("The page size must be 1 to " + MAX_PAGE + ".");
		}
		return limit;
	}

	private static RejectionReason reason(String value) {
		try {
			return RejectionReason.valueOf(value);
		}
		catch (IllegalArgumentException | NullPointerException ex) {
			throw new RuleViolation("The reason is not recognised.");
		}
	}

	private static String context(UUID dispensingId) {
		return "pharmacy.dispensing|" + dispensingId;
	}

	private static Forbidden denied() {
		return new Forbidden("Access is denied.");
	}

	private static NotFound notFoundShare() {
		return new NotFound("Prescription share not found.");
	}
}
