package tz.healthcare.modules.patient.application.service;

import java.time.Instant;
import java.time.LocalDate;
import java.util.List;
import java.util.Map;
import java.util.UUID;

import org.springframework.stereotype.Service;
import org.springframework.transaction.annotation.Transactional;

import tz.healthcare.modules.patient.application.dto.PatientDtos.AddDependantCommand;
import tz.healthcare.modules.patient.application.dto.PatientDtos.DependantIdentityView;
import tz.healthcare.modules.patient.application.dto.PatientDtos.DependantView;
import tz.healthcare.modules.patient.domain.model.Dependant;
import tz.healthcare.modules.patient.domain.model.DependantDetails;
import tz.healthcare.modules.patient.domain.model.EncryptedIdentity;
import tz.healthcare.modules.patient.domain.model.PatientPublicId;
import tz.healthcare.modules.patient.domain.repository.DependantRepository;
import tz.healthcare.modules.patient.domain.repository.PatientRepository;
import tz.healthcare.shared.audit.AuditEntry;
import tz.healthcare.shared.audit.AuditOutcome;
import tz.healthcare.shared.audit.AuditRecorder;
import tz.healthcare.shared.crypto.FieldCipher;
import tz.healthcare.shared.error.DomainExceptions.Conflict;
import tz.healthcare.shared.idempotency.IdempotencyKey;
import tz.healthcare.shared.error.DomainExceptions.NotFound;
import tz.healthcare.shared.error.DomainExceptions.RuleViolation;
import tz.healthcare.shared.security.CurrentActor;

/**
 * Children and wards represented by a patient (HCP-PRD-001 section 3, HCP-CLIN-002 section 14). Each gets a separate
 * Patient ID and an encrypted identity. The guardian is always the signed-in caller and a dependant is only found
 * through their own patient record, so a dependant id from another account is "not found". The authority is only
 * declared, never claimed as verified, and it expires; the only scope is booking.
 */
@Service
public class DependantService {

	private static final int MAX_ACTIVE = 10;
	private static final int ID_ATTEMPTS = 5;

	private final PatientRepository patients;
	private final DependantRepository dependants;
	private final AuditRecorder audit;
	private final FieldCipher cipher;

	DependantService(PatientRepository patients, DependantRepository dependants, AuditRecorder audit,
			FieldCipher cipher) {
		this.patients = patients;
		this.dependants = dependants;
		this.audit = audit;
		this.cipher = cipher;
	}

	@Transactional("patientsTx")
	public DependantView add(AddDependantCommand c, String idempotencyKey) {
		UUID guardian = guardianId();
		UUID userId = CurrentActor.require().userId();
		String key = IdempotencyKey.validate(idempotencyKey);
		String requestHash = key == null ? null : cipher.blindIndex("dependant.add|" + c);
		if (key != null) {
			var prior = dependants.findIdempotent(userId, key);
			if (prior.isPresent()) {
				IdempotencyKey.requireSameRequest(prior.get(), requestHash);
				return view(dependants.find(guardian, prior.get().resourceId()).orElseThrow(), LocalDate.now());
			}
		}
		DependantDetails details = new DependantDetails(c.legalName(), c.dateOfBirth(), c.relationship());
		if (dependants.countActive(guardian) >= MAX_ACTIVE) {
			throw new RuleViolation("The account has the most dependants it can hold.");
		}
		UUID id = UUID.randomUUID();
		LocalDate today = LocalDate.now();
		Dependant saved = null;
		for (int attempt = 0; attempt < ID_ATTEMPTS && saved == null; attempt++) {
			Dependant candidate = new Dependant(id, guardian, PatientPublicId.generate(), details.relationship(),
					"DECLARED", "BOOKING", details.validUntil(today), "ACTIVE", Instant.now());
			if (dependants.insert(candidate, cipher.encrypt(details.legalName(), context("legal_name", id)),
					cipher.encrypt(details.dateOfBirth().toString(), context("date_of_birth", id)))) {
				saved = candidate;
			}
		}
		if (saved == null) {
			throw new IllegalStateException("Could not allocate a unique patient id");
		}
		if (key != null) {
			dependants.storeIdempotent(userId, key, requestHash, id, Instant.now());
		}
		audit.record(AuditEntry.of("DEPENDANT_ADDED", AuditOutcome.SUCCESS, CurrentActor.require().userId(), "dependant",
				id.toString(), Map.of()));
		return view(saved, today);
	}

	@Transactional(value = "patientsTx", readOnly = true)
	public List<DependantView> list() {
		LocalDate today = LocalDate.now();
		return dependants.findByGuardian(guardianId()).stream().map(d -> view(d, today)).toList();
	}

	/** Reads the vault. Every read is audited, including the guardian's own. */
	@Transactional("patientsTx")
	public DependantIdentityView identity(UUID dependantId) {
		UUID guardian = guardianId();
		Dependant dependant = dependants.find(guardian, dependantId).orElseThrow(() -> new NotFound("Dependant not found."));
		EncryptedIdentity stored = dependants.findIdentity(guardian, dependantId)
				.orElseThrow(() -> new NotFound("Dependant not found."));
		DependantIdentityView identity = new DependantIdentityView(
				cipher.decrypt(stored.legalNameEnc(), context("legal_name", dependantId)),
				LocalDate.parse(cipher.decrypt(stored.dateOfBirthEnc(), context("date_of_birth", dependantId))));
		audit.record(AuditEntry.success("DEPENDANT_IDENTITY_READ", CurrentActor.require().userId(), "dependant",
				dependant.id().toString()));
		return identity;
	}

	@Transactional("patientsTx")
	public DependantView remove(UUID dependantId) {
		UUID guardian = guardianId();
		dependants.find(guardian, dependantId).orElseThrow(() -> new NotFound("Dependant not found."));
		if (!dependants.remove(guardian, dependantId, Instant.now())) {
			throw new Conflict("The dependant was already removed.");
		}
		audit.record(AuditEntry.success("DEPENDANT_REMOVED", CurrentActor.require().userId(), "dependant",
				dependantId.toString()));
		return view(dependants.find(guardian, dependantId).orElseThrow(), LocalDate.now());
	}

	private UUID guardianId() {
		return patients.findByUserId(CurrentActor.require().userId())
				.orElseThrow(() -> new NotFound("No patient profile for this account.")).id();
	}

	private static String context(String column, UUID dependantId) {
		return "patients.dependants." + column + ":" + dependantId;
	}

	private static DependantView view(Dependant d, LocalDate today) {
		return new DependantView(d.id(), d.publicId(), d.relationship(), d.authorityStatus(), d.accessScope(),
				d.validUntil(), d.status(), d.isInForce(today));
	}
}
