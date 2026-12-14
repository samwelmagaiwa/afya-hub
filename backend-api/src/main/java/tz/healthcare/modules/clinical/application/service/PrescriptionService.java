package tz.healthcare.modules.clinical.application.service;

import java.time.Clock;
import java.time.Duration;
import java.time.Instant;
import java.util.ArrayList;
import java.util.HashSet;
import java.util.List;
import java.util.Locale;
import java.util.Map;
import java.util.Set;
import java.util.UUID;

import org.springframework.stereotype.Service;
import org.springframework.transaction.annotation.Transactional;

import tools.jackson.core.type.TypeReference;
import tools.jackson.databind.json.JsonMapper;

import tz.healthcare.modules.clinical.application.dto.PrescriptionDtos.IssueCommand;
import tz.healthcare.modules.clinical.application.dto.PrescriptionDtos.Item;
import tz.healthcare.modules.clinical.application.dto.PrescriptionDtos.PrescriptionList;
import tz.healthcare.modules.clinical.application.dto.PrescriptionDtos.PrescriptionView;
import tz.healthcare.modules.clinical.domain.enums.CancelReason;
import tz.healthcare.modules.clinical.domain.enums.PrescriptionStatus;
import tz.healthcare.modules.clinical.domain.model.Cancellation;
import tz.healthcare.modules.clinical.domain.model.Prescription;
import tz.healthcare.modules.clinical.domain.model.StoredPrescription;
import tz.healthcare.modules.clinical.domain.repository.PrescriptionRepository;
import tz.healthcare.shared.audit.AuditEntry;
import tz.healthcare.shared.audit.AuditOutcome;
import tz.healthcare.shared.audit.AuditRecorder;
import tz.healthcare.shared.crypto.FieldCipher;
import tz.healthcare.shared.error.DomainExceptions.Forbidden;
import tz.healthcare.shared.error.DomainExceptions.NotFound;
import tz.healthcare.shared.error.DomainExceptions.RuleViolation;
import tz.healthcare.shared.idempotency.IdempotencyKey;
import tz.healthcare.shared.ports.EncounterDirectory;
import tz.healthcare.shared.ports.PatientDirectory;
import tz.healthcare.shared.ports.ProfessionalCatalogue;
import tz.healthcare.shared.ports.ProfessionalDirectory;
import tz.healthcare.shared.security.AccessMatrix;
import tz.healthcare.shared.security.Actor;
import tz.healthcare.shared.security.CurrentActor;
import tz.healthcare.shared.security.Permission;
import tz.healthcare.shared.validation.PlainText;

/**
 * Prescriptions. Only a verified, current doctor or dentist who is responsible for a consultation in progress issues one;
 * it is signed, never changed, encrypted, and ends by expiry or by a cancellation. Who may see an encounter is decided by
 * the encounters module (one place). Threat model: docs/security/PHASE4C_THREAT_MODEL.md.
 */
@Service
public class PrescriptionService {

	private static final JsonMapper JSON = JsonMapper.builder().build();
	private static final Set<String> ROUTES = Set.of("ORAL", "TOPICAL", "INHALED", "OPHTHALMIC", "OTIC", "NASAL", "RECTAL",
			"VAGINAL", "SUBLINGUAL", "INJECTION", "OTHER");
	private static final int MAX_ITEMS = 10;
	private static final int MAX_PER_ENCOUNTER = 20;
	private static final int DEFAULT_DAYS = 30;
	private static final int MAX_DAYS = 90;
	private static final int MAX_PAGE = 100;

	private final PrescriptionRepository repository;
	private final EncounterDirectory encounters;
	private final ProfessionalDirectory professionals;
	private final ProfessionalCatalogue catalogue;
	private final PatientDirectory patients;
	private final AuditRecorder audit;
	private final FieldCipher cipher;
	private final Clock clock = Clock.systemUTC();

	PrescriptionService(PrescriptionRepository repository, EncounterDirectory encounters, ProfessionalDirectory professionals,
			ProfessionalCatalogue catalogue, PatientDirectory patients, AuditRecorder audit, FieldCipher cipher) {
		this.repository = repository;
		this.encounters = encounters;
		this.professionals = professionals;
		this.catalogue = catalogue;
		this.patients = patients;
		this.audit = audit;
		this.cipher = cipher;
	}

	// ---- the prescriber ----

	/** Issues a signed prescription. The Idempotency-Key is required: a double tap must not issue twice. */
	@Transactional("clinicalTx")
	public PrescriptionView issue(UUID encounterId, IssueCommand c, String idempotencyKey) {
		Actor actor = CurrentActor.require();
		Prescriber prescriber = prescriber(actor);
		String key = IdempotencyKey.validate(idempotencyKey);
		if (key == null) {
			throw new RuleViolation("An Idempotency-Key header is required.");
		}
		if (!c.confirmsNoControlledMedicine()) {
			throw new RuleViolation("Confirm that no controlled medicine is prescribed. Controlled medicines cannot be prescribed here.");
		}
		List<Item> items = checkedItems(c.items());
		int days = c.validForDays() == null ? DEFAULT_DAYS : c.validForDays();
		if (days < 1 || days > MAX_DAYS) {
			throw new RuleViolation("A prescription is valid for 1 to " + MAX_DAYS + " days.");
		}
		String itemsJson = JSON.writeValueAsString(items);
		String requestHash = cipher.blindIndex("prescription.issue|" + encounterId + "|" + days + "|" + c.replacesPrescriptionId()
				+ "|" + itemsJson);
		var prior = repository.findIdempotent(actor.userId(), key);
		if (prior.isPresent()) {
			IdempotencyKey.requireSameRequest(prior.get(), requestHash);
			var existing = repository.find(prior.get().resourceId())
					.filter(s -> s.prescription().encounterId().equals(encounterId))
					.orElseThrow(PrescriptionService::notFoundEncounter);
			return view(existing, clock.instant());
		}

		var access = encounters.find(actor, encounterId).filter(a -> a.responsibleProfessional())
				.filter(a -> a.encounter().professionalId().equals(prescriber.professionalId()))
				.orElseThrow(PrescriptionService::notFoundEncounter);
		var encounter = access.encounter();
		if (!"IN_PROGRESS".equals(encounter.status())) {
			throw new RuleViolation("The consultation is completed. A prescription can no longer be issued in it.");
		}
		if (!"CONSULTATION".equals(encounter.family())) {
			throw new RuleViolation("A prescription can only be issued in a consultation.");
		}
		if (repository.countByEncounter(encounterId) >= MAX_PER_ENCOUNTER) {
			throw new RuleViolation("This consultation already has the most prescriptions allowed.");
		}
		Instant now = clock.instant();
		UUID replaces = c.replacesPrescriptionId();
		if (replaces != null) {
			StoredPrescription old = repository.find(replaces)
					.filter(s -> s.prescription().encounterId().equals(encounterId)
							&& s.prescription().professionalId().equals(prescriber.professionalId()))
					.orElseThrow(() -> new RuleViolation("The prescription to replace was not found in this consultation."));
			if (old.statusAt(now) != PrescriptionStatus.ACTIVE) {
				throw new RuleViolation("Only an active prescription can be replaced.");
			}
		}
		UUID id = UUID.randomUUID();
		Prescription prescription = new Prescription(id, encounterId, encounter.patientId(), encounter.subjectId(),
				encounter.subjectPublicId(), prescriber.professionalId(), prescriber.displayName(), prescriber.professionCode(),
				encounter.facilityId(), items.size(), cipher.encrypt(itemsJson, context(id)), replaces, now,
				now.plus(Duration.ofDays(days)));
		repository.insert(prescription);
		if (replaces != null && !repository.insertCancellation(new Cancellation(replaces, prescriber.professionalId(),
				CancelReason.REPLACED, now))) {
			// Someone cancelled it in between. Throwing rolls the new prescription back too.
			throw new RuleViolation("That prescription is no longer active.");
		}
		repository.storeIdempotent(actor.userId(), key, requestHash, id, now);
		audit.record(AuditEntry.of("PRESCRIPTION_ISSUED", AuditOutcome.SUCCESS, actor.userId(), "prescription", id.toString(),
				Map.of("items", String.valueOf(items.size()), "replaces", String.valueOf(replaces != null))));
		return view(new StoredPrescription(prescription, null), now);
	}

	/** Cancels an active prescription. Only the prescriber who wrote it. The patient cannot. */
	@Transactional("clinicalTx")
	public PrescriptionView cancel(UUID id, String reason) {
		Actor actor = CurrentActor.require();
		Prescriber prescriber = prescriber(actor);
		CancelReason code = cancelReason(reason);
		StoredPrescription stored = repository.find(id)
				.filter(s -> s.prescription().professionalId().equals(prescriber.professionalId()))
				.orElseThrow(PrescriptionService::notFound);
		Instant now = clock.instant();
		if (stored.statusAt(now) != PrescriptionStatus.ACTIVE) {
			throw new RuleViolation("Only an active prescription can be cancelled.");
		}
		Cancellation cancellation = new Cancellation(id, prescriber.professionalId(), code, now);
		if (!repository.insertCancellation(cancellation)) {
			throw new RuleViolation("This prescription was already cancelled.");
		}
		audit.record(AuditEntry.of("PRESCRIPTION_CANCELLED", AuditOutcome.SUCCESS, actor.userId(), "prescription", id.toString(),
				Map.of("reason", code.name())));
		return view(new StoredPrescription(stored.prescription(), cancellation), now);
	}

	// ---- reading: the prescriber or the patient it is about ----

	@Transactional(value = "clinicalTx", readOnly = true)
	public PrescriptionView get(UUID id) {
		Actor actor = CurrentActor.require();
		StoredPrescription stored = repository.find(id).orElseThrow(PrescriptionService::notFound);
		var access = encounters.find(actor, stored.prescription().encounterId()).orElseThrow(PrescriptionService::notFound);
		audit.record(AuditEntry.of("PRESCRIPTION_READ", AuditOutcome.SUCCESS, actor.userId(), "prescription", id.toString(),
				Map.of("reader", reader(access))));
		return view(stored, clock.instant());
	}

	@Transactional(value = "clinicalTx", readOnly = true)
	public PrescriptionList forEncounter(UUID encounterId) {
		Actor actor = CurrentActor.require();
		var access = encounters.find(actor, encounterId).orElseThrow(PrescriptionService::notFoundEncounter);
		Instant now = clock.instant();
		List<PrescriptionView> items = repository.byEncounter(encounterId).stream().map(s -> view(s, now)).toList();
		// The entry is written before the content is returned; if it cannot be written the read fails.
		audit.record(AuditEntry.of("PRESCRIPTION_READ", AuditOutcome.SUCCESS, actor.userId(), "encounter",
				encounterId.toString(), Map.of("reader", reader(access), "count", String.valueOf(items.size()))));
		return new PrescriptionList(items);
	}

	/** The signed-in patient's prescriptions, for themselves and for dependants they still represent. */
	@Transactional(value = "clinicalTx", readOnly = true)
	public List<PrescriptionView> mine(String status, Integer size) {
		Actor actor = CurrentActor.require();
		if (!AccessMatrix.of("PATIENT").contains(Permission.PATIENT_RECORD_READ_OWN)) {
			throw new Forbidden("Access is denied.");
		}
		var patient = patients.findByUser(actor.userId()).orElseThrow(() -> new Forbidden("Access is denied."));
		PrescriptionStatus wanted = status(status);
		int limit = size == null ? 50 : size;
		if (limit < 1 || limit > MAX_PAGE) {
			throw new RuleViolation("The page size must be 1 to " + MAX_PAGE + ".");
		}
		Instant now = clock.instant();
		List<PrescriptionView> items = repository.byPatient(patient.patientId(), 200).stream()
				.filter(s -> s.prescription().subjectId().equals(patient.patientId())
						|| patients.findDependant(patient.patientId(), s.prescription().subjectId()).isPresent())
				.filter(s -> wanted == null || s.statusAt(now) == wanted).limit(limit).map(s -> view(s, now)).toList();
		audit.record(AuditEntry.of("PRESCRIPTION_LIST_READ", AuditOutcome.SUCCESS, actor.userId(), "prescription", null,
				Map.of("count", String.valueOf(items.size()))));
		return items;
	}

	// ---- rules ----

	private record Prescriber(UUID professionalId, String displayName, String professionCode) {
	}

	/** A verified, current professional whose profession may prescribe. The answer never says which test failed. */
	private Prescriber prescriber(Actor actor) {
		var ref = professionals.findByUser(actor.userId()).orElseThrow(PrescriptionService::denied);
		var current = catalogue.findDiscoverable(List.of(ref.professionalId()), null).stream().findFirst()
				.orElseThrow(PrescriptionService::denied);
		if (!AccessMatrix.of("PROFESSION:" + current.professionCode()).contains(Permission.PRESCRIBE)) {
			throw denied();
		}
		return new Prescriber(current.professionalId(), current.displayName(), current.professionCode());
	}

	private static List<Item> checkedItems(List<Item> given) {
		if (given == null || given.isEmpty() || given.size() > MAX_ITEMS) {
			throw new RuleViolation("A prescription has 1 to " + MAX_ITEMS + " items.");
		}
		List<Item> out = new ArrayList<>();
		Set<String> names = new HashSet<>();
		for (Item i : given) {
			if (i == null) {
				throw new RuleViolation("An item is empty.");
			}
			if (i.route() == null || !ROUTES.contains(i.route())) {
				throw new RuleViolation("The route of an item is not recognised.");
			}
			if (i.durationDays() < 1 || i.durationDays() > MAX_DAYS || i.quantity() < 1 || i.quantity() > 1000) {
				throw new RuleViolation("The duration or the quantity of an item is out of range.");
			}
			Item item = new Item(text(i.medicine(), 120, true, "medicine"), text(i.strength(), 40, false, "strength"),
					text(i.form(), 40, false, "form"), i.route(), text(i.dose(), 80, true, "dose"),
					text(i.frequency(), 80, true, "frequency"), i.durationDays(), i.quantity(),
					text(i.quantityUnit(), 20, true, "quantity unit"), text(i.instructions(), 300, false, "instructions"));
			// The same medicine twice in one prescription is nearly always a double entry, and a double dose.
			if (!names.add(item.medicine().toLowerCase(Locale.ROOT).replaceAll("\\s+", ""))) {
				throw new RuleViolation("A medicine can appear only once in a prescription.");
			}
			out.add(item);
		}
		return out;
	}

	private static String text(String value, int max, boolean required, String what) {
		if (value == null || value.isBlank()) {
			if (required) {
				throw new RuleViolation("The " + what + " is required.");
			}
			return "";
		}
		String checked = PlainText.checkClinical(value.strip());
		if (checked.length() > max) {
			throw new RuleViolation("The " + what + " can be at most " + max + " characters.");
		}
		return checked;
	}

	private static CancelReason cancelReason(String value) {
		try {
			CancelReason reason = CancelReason.valueOf(value);
			if (reason == CancelReason.REPLACED) {
				throw new RuleViolation("A prescription is replaced by issuing a new one that names it.");
			}
			return reason;
		}
		catch (IllegalArgumentException | NullPointerException ex) {
			throw new RuleViolation("The reason is not recognised.");
		}
	}

	private static PrescriptionStatus status(String value) {
		if (value == null) {
			return null;
		}
		try {
			return PrescriptionStatus.valueOf(value);
		}
		catch (IllegalArgumentException ex) {
			throw new RuleViolation("The status is not recognised.");
		}
	}

	private static String reader(EncounterDirectory.EncounterAccess access) {
		return access.responsibleProfessional() ? "PROVIDER" : "PATIENT";
	}

	private PrescriptionView view(StoredPrescription s, Instant now) {
		Prescription p = s.prescription();
		List<Item> items = JSON.readValue(cipher.decrypt(p.itemsEnc(), context(p.id())), new TypeReference<List<Item>>() {
		});
		Cancellation c = s.cancellation();
		return new PrescriptionView(p.id(), p.encounterId(), s.statusAt(now).name(), p.issuedAt(), p.expiresAt(),
				p.prescriberName(), p.professionCode(), p.subjectPublicId(), p.replacesId(),
				c == null ? null : c.cancelledAt(), c == null ? null : c.reason().name(), items);
	}

	/** Binds the ciphertext to its prescription, so it cannot be copied to another row and still be read. */
	private static String context(UUID prescriptionId) {
		return "prescription|" + prescriptionId;
	}

	private static Forbidden denied() {
		return new Forbidden("Access is denied.");
	}

	private static NotFound notFound() {
		return new NotFound("Prescription not found.");
	}

	private static NotFound notFoundEncounter() {
		return new NotFound("Consultation not found.");
	}
}
