package tz.healthcare.modules.patient.application.service;

import java.time.Instant;
import java.time.LocalDate;
import java.util.Map;
import java.util.UUID;

import org.springframework.beans.factory.annotation.Value;
import org.springframework.stereotype.Service;
import org.springframework.transaction.annotation.Transactional;

import tz.healthcare.modules.patient.application.dto.PatientDtos.PatientIdentityView;
import tz.healthcare.modules.patient.application.dto.PatientDtos.PatientProfileView;
import tz.healthcare.modules.patient.application.dto.PatientDtos.RegisterPatientCommand;
import tz.healthcare.modules.patient.domain.model.EncryptedIdentity;
import tz.healthcare.modules.patient.domain.model.PatientDetails;
import tz.healthcare.modules.patient.domain.model.PatientProfile;
import tz.healthcare.modules.patient.domain.model.PatientPublicId;
import tz.healthcare.modules.patient.domain.repository.PatientRepository;
import tz.healthcare.shared.audit.AuditEntry;
import tz.healthcare.shared.audit.AuditOutcome;
import tz.healthcare.shared.audit.AuditRecorder;
import tz.healthcare.shared.crypto.FieldCipher;
import tz.healthcare.shared.error.DomainExceptions.Conflict;
import tz.healthcare.shared.error.DomainExceptions.NotFound;
import tz.healthcare.shared.error.DomainExceptions.RuleViolation;
import tz.healthcare.shared.security.CurrentActor;

/**
 * Patient registration and the caller's own record. No method takes a patient id from the client: the record is
 * always found through the authenticated caller, so one patient cannot reach another's data by changing an id.
 * Identity attributes are encrypted before they reach the database, bound to their row and column.
 */
@Service
public class PatientRegistryService {

	private static final int ID_ATTEMPTS = 5;

	private final PatientRepository patients;
	private final AuditRecorder audit;
	private final FieldCipher cipher;
	private final String currentNoticeVersion;

	PatientRegistryService(PatientRepository patients, AuditRecorder audit, FieldCipher cipher,
			@Value("${afya.privacy.current-notice-version}") String currentNoticeVersion) {
		this.patients = patients;
		this.audit = audit;
		this.cipher = cipher;
		this.currentNoticeVersion = currentNoticeVersion;
	}

	@Transactional("patientsTx")
	public PatientProfileView register(RegisterPatientCommand command) {
		UUID userId = CurrentActor.require().userId();
		PatientDetails details = new PatientDetails(command.legalName(), command.dateOfBirth(), command.phone(),
				command.preferredLanguage());
		if (!currentNoticeVersion.equals(command.privacyNoticeVersion())) {
			throw new RuleViolation("The privacy notice version is not the current one.");
		}
		if (patients.findByUserId(userId).isPresent()) {
			throw new Conflict("A patient profile already exists for this account.");
		}
		UUID id = UUID.randomUUID();
		PatientProfile profile = null;
		for (int attempt = 0; attempt < ID_ATTEMPTS && profile == null; attempt++) {
			PatientProfile candidate = new PatientProfile(id, userId, PatientPublicId.generate(),
					details.preferredLanguage(), "ACTIVE", command.privacyNoticeVersion(), Instant.now());
			if (patients.insertProfile(candidate)) {
				profile = candidate;
			}
			else if (patients.findByUserId(userId).isPresent()) {
				throw new Conflict("A patient profile already exists for this account.");
			}
		}
		if (profile == null) {
			throw new IllegalStateException("Could not allocate a unique patient id");
		}
		patients.insertIdentity(id, encrypt(id, details));
		audit.record(AuditEntry.of("PATIENT_REGISTERED", AuditOutcome.SUCCESS, userId, "patient", id.toString(),
				Map.of()));
		return view(profile);
	}

	@Transactional(value = "patientsTx", readOnly = true)
	public PatientProfileView me() {
		return view(own());
	}

	/** Reads the identity vault. Every read is audited, including the owner's. */
	@Transactional("patientsTx")
	public PatientIdentityView myIdentity() {
		PatientProfile profile = own();
		EncryptedIdentity stored = patients.findIdentity(profile.id()).orElseThrow(() -> new NotFound("Not found."));
		PatientIdentityView identity = new PatientIdentityView(
				cipher.decrypt(stored.legalNameEnc(), context("legal_name", profile.id())),
				LocalDate.parse(cipher.decrypt(stored.dateOfBirthEnc(), context("date_of_birth", profile.id()))),
				cipher.decrypt(stored.phoneEnc(), context("phone", profile.id())));
		audit.record(AuditEntry.success("PATIENT_IDENTITY_READ", profile.userId(), "patient", profile.id().toString()));
		return identity;
	}

	private PatientProfile own() {
		return patients.findByUserId(CurrentActor.require().userId())
				.orElseThrow(() -> new NotFound("No patient profile for this account."));
	}

	private EncryptedIdentity encrypt(UUID patientId, PatientDetails d) {
		return new EncryptedIdentity(cipher.encrypt(d.legalName(), context("legal_name", patientId)),
				cipher.encrypt(d.dateOfBirth().toString(), context("date_of_birth", patientId)),
				cipher.encrypt(d.phone(), context("phone", patientId)), cipher.blindIndex(d.phone()));
	}

	private static String context(String column, UUID patientId) {
		return "patients.patient_identity." + column + ":" + patientId;
	}

	private static PatientProfileView view(PatientProfile p) {
		return new PatientProfileView(p.publicId(), p.preferredLanguage(), p.status());
	}
}
