package tz.healthcare.modules.telehealth.application.service;

import java.security.SecureRandom;
import java.time.Clock;
import java.time.Duration;
import java.time.Instant;
import java.util.Base64;
import java.util.HexFormat;
import java.util.Map;
import java.util.UUID;

import org.springframework.boot.context.properties.EnableConfigurationProperties;
import org.springframework.stereotype.Service;
import org.springframework.transaction.annotation.Transactional;

import tz.healthcare.modules.telehealth.application.dto.TelehealthDtos.JoinView;
import tz.healthcare.modules.telehealth.application.dto.TelehealthDtos.SessionView;
import tz.healthcare.modules.telehealth.application.port.VideoProvider;
import tz.healthcare.modules.telehealth.domain.enums.ConnectionProblem;
import tz.healthcare.modules.telehealth.domain.enums.PatientState;
import tz.healthcare.modules.telehealth.domain.enums.SessionOutcome;
import tz.healthcare.modules.telehealth.domain.enums.SessionStatus;
import tz.healthcare.modules.telehealth.domain.enums.Side;
import tz.healthcare.modules.telehealth.domain.model.TeleSession;
import tz.healthcare.modules.telehealth.domain.repository.TelehealthRepository;
import tz.healthcare.shared.audit.AuditEntry;
import tz.healthcare.shared.audit.AuditOutcome;
import tz.healthcare.shared.audit.AuditRecorder;
import tz.healthcare.shared.crypto.FieldCipher;
import tz.healthcare.shared.error.DomainExceptions.Conflict;
import tz.healthcare.shared.error.DomainExceptions.Forbidden;
import tz.healthcare.shared.error.DomainExceptions.NotFound;
import tz.healthcare.shared.error.DomainExceptions.RuleViolation;
import tz.healthcare.shared.error.DomainExceptions.Unavailable;
import tz.healthcare.shared.ports.AppointmentDirectory;
import tz.healthcare.shared.ports.AppointmentDirectory.AppointmentRef;
import tz.healthcare.shared.ports.PatientDirectory;
import tz.healthcare.shared.ports.ProfessionalDirectory;
import tz.healthcare.shared.security.AccessMatrix;
import tz.healthcare.shared.security.Actor;
import tz.healthcare.shared.security.CurrentActor;
import tz.healthcare.shared.security.Permission;

/**
 * Video visits: waiting room, admission, join tokens and the end. Every call works out again who the caller is to the
 * appointment and whether the appointment still qualifies; nothing is remembered from an earlier call. Threat model:
 * docs/security/PHASE6D_THREAT_MODEL.md; vendor and tokens: ADR-007.
 */
@Service
@EnableConfigurationProperties(TelehealthProperties.class)
public class TelehealthService {

	private static final int MAX_SESSIONS_PER_APPOINTMENT = 5;
	private static final int MAX_PROBLEMS_PER_SESSION = 20;
	private static final long MAX_UID = 0xFFFF_FFFFL;
	private static final Duration SHORTEST_TOKEN = Duration.ofSeconds(30);
	private static final String ENCRYPTION_MODE = "AES_256_GCM2";
	private static final int KEY_BYTES = 32;

	private final TelehealthRepository repository;
	private final AppointmentDirectory appointments;
	private final PatientDirectory patients;
	private final ProfessionalDirectory professionals;
	private final SessionRules rules;
	private final SessionCloser closer;
	private final VideoProvider video;
	private final AuditRecorder audit;
	private final FieldCipher cipher;
	private final TelehealthProperties properties;
	private final SecureRandom random = new SecureRandom();
	private final Clock clock = Clock.systemUTC();

	TelehealthService(TelehealthRepository repository, AppointmentDirectory appointments, PatientDirectory patients,
			ProfessionalDirectory professionals, SessionRules rules, SessionCloser closer, VideoProvider video,
			AuditRecorder audit, FieldCipher cipher, TelehealthProperties properties) {
		this.repository = repository;
		this.appointments = appointments;
		this.patients = patients;
		this.professionals = professionals;
		this.rules = rules;
		this.closer = closer;
		this.video = video;
		this.audit = audit;
		this.cipher = cipher;
		this.properties = properties;
	}

	/** The open session of an appointment, creating it if there is none. */
	@Transactional("telehealthTx")
	public SessionView open(UUID appointmentId) {
		Actor actor = CurrentActor.require();
		AppointmentRef a = appointments.find(appointmentId).orElseThrow(TelehealthService::notFound);
		Side side = side(actor, a);
		requireAvailable();

		repository.lockAppointment(a.id());
		var existing = repository.findOpenByAppointment(a.id());
		requireEligible(a, existing.isPresent());
		if (existing.isPresent()) {
			return view(existing.get(), side);
		}
		int earlier = repository.countByAppointment(a.id());
		if (earlier > 0 && side != Side.PROVIDER) {
			throw new Conflict("This video visit has ended. Your clinician can open it again.");
		}
		if (earlier >= MAX_SESSIONS_PER_APPOINTMENT) {
			throw new RuleViolation("This appointment cannot have another video visit. Book a new appointment.");
		}
		Instant now = clock.instant();
		UUID id = UUID.randomUUID();
		long patientUid = newUid(0);
		TeleSession s = new TeleSession(id, a.id(), a.professionalId(), a.subjectPublicId(), a.subjectRelationship(),
				a.providerName(), a.startsAt(), a.endsAt(), HexFormat.of().formatHex(randomBytes(16)), patientUid,
				newUid(patientUid), cipher.encrypt(newMediaKey(), mediaContext(id)), SessionStatus.OPEN,
				PatientState.ABSENT, null, null, null, false, null, now);
		repository.insert(s);
		repository.appendEvent(id, "OPENED", side, actor.userId(), null, now);
		record("TELEHEALTH_SESSION_OPENED", actor, id, side);
		return view(s, side);
	}

	@Transactional(value = "telehealthTx", readOnly = true)
	public SessionView get(UUID id) {
		Actor actor = CurrentActor.require();
		TeleSession s = repository.find(id).orElseThrow(TelehealthService::notFound);
		return view(s, side(actor, appointment(s)));
	}

	/** The patient accepts the limits of remote care and waits to be admitted (T4). */
	@Transactional("telehealthTx")
	public SessionView enterWaitingRoom(UUID id, boolean limitationsAcknowledged, boolean inTanzania) {
		Actor actor = CurrentActor.require();
		Participant p = locked(actor, id);
		require(p, Side.PATIENT);
		requireAvailable();
		requireOpen(p.session());
		requireEligible(p.appointment(), true);
		if (!limitationsAcknowledged) {
			throw new RuleViolation("Read and accept what a video visit cannot do before you continue.");
		}
		if (!inTanzania) {
			throw new RuleViolation(
					"A video visit is only available while you are in Tanzania. In an emergency, contact local emergency services.");
		}
		if (p.session().patientState() != PatientState.ABSENT) {
			return view(p.session(), Side.PATIENT);
		}
		Instant now = clock.instant();
		repository.markWaiting(id, now);
		repository.appendEvent(id, "WAITING", Side.PATIENT, actor.userId(), null, now);
		record("TELEHEALTH_WAITING_ROOM_ENTERED", actor, id, Side.PATIENT);
		return view(reload(id), Side.PATIENT);
	}

	@Transactional("telehealthTx")
	public SessionView admit(UUID id) {
		Actor actor = CurrentActor.require();
		Participant p = locked(actor, id);
		require(p, Side.PROVIDER);
		requireAvailable();
		requireOpen(p.session());
		requireEligible(p.appointment(), true);
		if (p.session().patientState() == PatientState.ADMITTED) {
			return view(p.session(), Side.PROVIDER);
		}
		if (p.session().patientState() != PatientState.WAITING) {
			throw new Conflict("The patient is not in the waiting room.");
		}
		Instant now = clock.instant();
		repository.markAdmitted(id, now);
		repository.appendEvent(id, "ADMITTED", Side.PROVIDER, actor.userId(), null, now);
		record("TELEHEALTH_PATIENT_ADMITTED", actor, id, Side.PROVIDER);
		return view(reload(id), Side.PROVIDER);
	}

	/** Sends the patient out. If they had been admitted their token is revoked and their number changes (T8). */
	@Transactional("telehealthTx")
	public SessionView remove(UUID id) {
		Actor actor = CurrentActor.require();
		Participant p = locked(actor, id);
		require(p, Side.PROVIDER);
		TeleSession s = p.session();
		requireOpen(s);
		if (s.patientState() == PatientState.ABSENT) {
			return view(s, Side.PROVIDER);
		}
		Instant now = clock.instant();
		if (s.patientState() == PatientState.ADMITTED) {
			repository.orderRevocation(id, s.channel(), s.patientUid(), now, closer.tokensDeadBy(now));
		}
		repository.markRemoved(id, newUid(s.providerUid()));
		repository.appendEvent(id, "REMOVED", Side.PROVIDER, actor.userId(), null, now);
		record("TELEHEALTH_PATIENT_REMOVED", actor, id, Side.PROVIDER);
		return view(reload(id), Side.PROVIDER);
	}

	/**
	 * A short-lived token for the caller's own side. The row lock makes a removal or an end wait, so it always revokes
	 * what was issued before it.
	 */
	@Transactional("telehealthTx")
	public JoinView joinToken(UUID id) {
		Actor actor = CurrentActor.require();
		Participant p = locked(actor, id);
		requireAvailable();
		TeleSession s = p.session();
		requireOpen(s);
		requireEligible(p.appointment(), true);
		if (p.side() == Side.PATIENT && s.patientState() != PatientState.ADMITTED) {
			throw new RuleViolation("Please wait for your clinician to let you in.");
		}
		Instant now = clock.instant();
		Duration lifetime = Duration.ofMinutes(properties.tokenMinutes());
		Duration untilClose = Duration.between(now, rules.closesAt(p.appointment().endsAt()));
		if (untilClose.compareTo(lifetime) < 0) {
			lifetime = untilClose.compareTo(SHORTEST_TOKEN) < 0 ? SHORTEST_TOKEN : untilClose;
		}
		long own = p.side() == Side.PATIENT ? s.patientUid() : s.providerUid();
		long other = p.side() == Side.PATIENT ? s.providerUid() : s.patientUid();
		String[] media = cipher.decrypt(s.mediaKeyEnc(), mediaContext(id)).split("\\.", 2);
		String token = video.joinToken(s.channel(), own, lifetime);
		repository.appendEvent(id, "TOKEN_ISSUED", p.side(), actor.userId(), null, now);
		record("TELEHEALTH_JOIN_TOKEN_ISSUED", actor, id, p.side());
		return new JoinView(video.appId(), s.channel(), own, other, token, now.plus(lifetime), ENCRYPTION_MODE, media[0],
				media[1]);
	}

	@Transactional("telehealthTx")
	public void reportProblem(UUID id, String problemCode) {
		Actor actor = CurrentActor.require();
		ConnectionProblem problem = known(ConnectionProblem.class, problemCode, "Choose a connection problem.");
		Participant p = locked(actor, id);
		requireOpen(p.session());
		if (repository.countConnectionProblems(id) < MAX_PROBLEMS_PER_SESSION) {
			repository.appendProblem(id, p.side(), actor.userId(), problem, clock.instant());
		}
	}

	@Transactional("telehealthTx")
	public SessionView end(UUID id, String outcomeCode, boolean identityConfirmed) {
		Actor actor = CurrentActor.require();
		SessionOutcome outcome = known(SessionOutcome.class, outcomeCode, "Choose how the visit ended.");
		Participant p = locked(actor, id);
		require(p, Side.PROVIDER);
		TeleSession s = p.session();
		requireOpen(s);
		if (!outcome.recordedByClinician()) {
			throw new RuleViolation("Choose how the visit ended.");
		}
		if (outcome.needsIdentityCheck()) {
			if (s.admittedAt() == null) {
				throw new RuleViolation("The patient never joined this visit.");
			}
			if (!identityConfirmed) {
				throw new RuleViolation("Confirm that you checked the patient's identity.");
			}
		}
		closer.close(s, outcome, identityConfirmed, Side.PROVIDER, actor.userId());
		return view(reload(id), Side.PROVIDER);
	}

	// ---- who is asking ----

	private record Participant(TeleSession session, AppointmentRef appointment, Side side) {
	}

	private Participant locked(Actor actor, UUID id) {
		TeleSession s = repository.findForUpdate(id).orElseThrow(TelehealthService::notFound);
		AppointmentRef a = appointment(s);
		return new Participant(s, a, side(actor, a));
	}

	private AppointmentRef appointment(TeleSession s) {
		return appointments.find(s.appointmentId()).orElseThrow(TelehealthService::notFound);
	}

	/**
	 * The side of the appointment the caller is on: the assigned professional, verified and current, or the patient who
	 * booked (for a dependant, only while the guardian's authority is in force). Anyone else gets "not found" (T3).
	 */
	private Side side(Actor actor, AppointmentRef a) {
		var professional = professionals.findByUser(actor.userId());
		if (professional.isPresent() && professional.get().professionalId().equals(a.professionalId())) {
			if (!rules.professionalMayConduct(a.professionalId())) {
				throw notFound();
			}
			return Side.PROVIDER;
		}
		var patient = patients.findByUser(actor.userId()).orElseThrow(TelehealthService::notFound);
		if (!patient.patientId().equals(a.patientId())
				|| !AccessMatrix.of("PATIENT").contains(Permission.TELECONSULT_JOIN_OWN)
				|| (!a.subjectId().equals(a.patientId())
						&& patients.findDependant(a.patientId(), a.subjectId()).isEmpty())) {
			throw notFound();
		}
		return Side.PATIENT;
	}

	private static void require(Participant p, Side side) {
		if (p.side() != side) {
			throw new Forbidden("Access is denied.");
		}
	}

	private static void requireOpen(TeleSession s) {
		if (!s.open()) {
			throw new Conflict("This video visit has ended.");
		}
	}

	private void requireEligible(AppointmentRef a, boolean visitAlreadyOpen) {
		if (!(visitAlreadyOpen ? rules.openVisitMayContinue(a) : rules.remoteAndConfirmed(a))) {
			throw new RuleViolation("A video visit needs a confirmed video appointment.");
		}
		Instant now = clock.instant();
		if (now.isBefore(rules.opensAt(a.startsAt()))) {
			throw new RuleViolation("It is too early to join this video visit.");
		}
		if (now.isAfter(rules.closesAt(a.endsAt()))) {
			throw new RuleViolation("The time for this video visit has passed.");
		}
	}

	private void requireAvailable() {
		if (!video.available()) {
			throw new Unavailable("Video visits are not available.");
		}
	}

	// ---- helpers ----

	private static <E extends Enum<E>> E known(Class<E> type, String code, String message) {
		for (E value : type.getEnumConstants()) {
			if (value.name().equals(code)) {
				return value;
			}
		}
		throw new RuleViolation(message);
	}

	private TeleSession reload(UUID id) {
		return repository.find(id).orElseThrow(TelehealthService::notFound);
	}

	private byte[] randomBytes(int length) {
		byte[] bytes = new byte[length];
		random.nextBytes(bytes);
		return bytes;
	}

	/** A participant number from 1 to 2^32-1, never 0 (0 would let a token be used by any number). */
	private long newUid(long mustDifferFrom) {
		long uid;
		do {
			uid = random.nextLong(1, MAX_UID + 1);
		}
		while (uid == mustDifferFrom);
		return uid;
	}

	/** {@code base64(key).base64(salt)}, 32 random bytes each. */
	private String newMediaKey() {
		var base64 = Base64.getEncoder();
		return base64.encodeToString(randomBytes(KEY_BYTES)) + "." + base64.encodeToString(randomBytes(KEY_BYTES));
	}

	private static String mediaContext(UUID sessionId) {
		return "telehealth.sessions.media_key|" + sessionId;
	}

	private void record(String action, Actor actor, UUID sessionId, Side side) {
		audit.record(AuditEntry.of(action, AuditOutcome.SUCCESS, actor.userId(), "telehealthSession",
				sessionId.toString(), Map.of("side", side.name())));
	}

	private static NotFound notFound() {
		return new NotFound("Video visit not found.");
	}

	private SessionView view(TeleSession s, Side side) {
		return new SessionView(s.id(), s.appointmentId(), s.status().name(), side.name(), s.patientState().name(),
				s.providerName(), s.patientPublicId(), s.subjectRelationship(), s.startsAt(), s.endsAt(),
				rules.opensAt(s.startsAt()), rules.closesAt(s.endsAt()), s.outcome() == null ? null : s.outcome().name(),
				s.endedAt());
	}
}
