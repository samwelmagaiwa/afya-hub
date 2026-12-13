package tz.healthcare.modules.patient.application.service;

import java.time.Instant;
import java.util.Arrays;
import java.util.List;
import java.util.Map;
import java.util.UUID;
import java.util.function.Function;
import java.util.stream.Collectors;

import org.springframework.beans.factory.annotation.Value;
import org.springframework.stereotype.Service;
import org.springframework.transaction.annotation.Transactional;

import tz.healthcare.modules.patient.application.dto.PatientDtos.ConsentCommand;
import tz.healthcare.modules.patient.application.dto.PatientDtos.ConsentView;
import tz.healthcare.modules.patient.domain.enums.ConsentPurpose;
import tz.healthcare.modules.patient.domain.model.ConsentState;
import tz.healthcare.modules.patient.domain.repository.ConsentRepository;
import tz.healthcare.modules.patient.domain.repository.PatientRepository;
import tz.healthcare.shared.audit.AuditEntry;
import tz.healthcare.shared.audit.AuditOutcome;
import tz.healthcare.shared.audit.AuditRecorder;
import tz.healthcare.shared.error.DomainExceptions.NotFound;
import tz.healthcare.shared.error.DomainExceptions.RuleViolation;
import tz.healthcare.shared.security.CurrentActor;

/**
 * Purpose-specific, versioned and time-stamped consent (HCP-CLIN-002 section 14). Withdrawal adds an event and
 * erases nothing. Granting is only accepted against the notice version currently in force. The patient is always
 * the signed-in caller.
 */
@Service
public class ConsentService {

	private final PatientRepository patients;
	private final ConsentRepository consents;
	private final AuditRecorder audit;
	private final String currentNoticeVersion;

	ConsentService(PatientRepository patients, ConsentRepository consents, AuditRecorder audit,
			@Value("${afya.privacy.current-notice-version}") String currentNoticeVersion) {
		this.patients = patients;
		this.consents = consents;
		this.audit = audit;
		this.currentNoticeVersion = currentNoticeVersion;
	}

	/** Every purpose, with its current state; a purpose never answered is {@code NOT_SET}. */
	@Transactional(value = "patientsTx", readOnly = true)
	public List<ConsentView> list() {
		Map<ConsentPurpose, ConsentState> latest = consents.latest(patientId()).stream()
				.collect(Collectors.toMap(ConsentState::purpose, Function.identity()));
		return Arrays.stream(ConsentPurpose.values()).map(p -> {
			ConsentState s = latest.get(p);
			return s == null ? new ConsentView(p.name(), "NOT_SET", null, null)
					: new ConsentView(p.name(), s.granted() ? "GRANTED" : "WITHDRAWN", s.noticeVersion(), s.capturedAt());
		}).toList();
	}

	@Transactional("patientsTx")
	public List<ConsentView> set(ConsentCommand c) {
		UUID patientId = patientId();
		ConsentPurpose purpose = parse(c.purpose());
		if (c.granted() && !currentNoticeVersion.equals(c.noticeVersion())) {
			throw new RuleViolation("The privacy notice version is not the current one.");
		}
		boolean already = consents.latest(patientId).stream()
				.anyMatch(s -> s.purpose() == purpose && s.granted() == c.granted());
		if (!already && (c.granted() || consents.latest(patientId).stream().anyMatch(s -> s.purpose() == purpose))) {
			consents.append(patientId, purpose, c.granted(), currentNoticeVersion, Instant.now());
			audit.record(AuditEntry.of("CONSENT_CHANGED", AuditOutcome.SUCCESS, CurrentActor.require().userId(),
					"patient", patientId.toString(), Map.of("purpose", purpose.name(), "granted", String.valueOf(c.granted()))));
		}
		return list();
	}

	private UUID patientId() {
		return patients.findByUserId(CurrentActor.require().userId()).orElseThrow(
				() -> new NotFound("No patient profile for this account.")).id();
	}

	private static ConsentPurpose parse(String value) {
		try {
			return ConsentPurpose.valueOf(value);
		}
		catch (IllegalArgumentException | NullPointerException ex) {
			throw new RuleViolation("The purpose is not valid.");
		}
	}
}
