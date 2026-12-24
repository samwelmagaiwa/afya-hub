package tz.healthcare.modules.followup.application.service;

import java.time.Clock;
import java.time.Duration;
import java.time.Instant;
import java.util.ArrayList;
import java.util.HashSet;
import java.util.List;
import java.util.Map;
import java.util.Set;
import java.util.UUID;
import java.util.regex.Pattern;

import org.springframework.stereotype.Service;
import org.springframework.transaction.annotation.Transactional;

import tools.jackson.core.type.TypeReference;
import tools.jackson.databind.json.JsonMapper;

import tz.healthcare.modules.followup.application.dto.FollowUpDtos.Answer;
import tz.healthcare.modules.followup.application.dto.FollowUpDtos.EpisodeView;
import tz.healthcare.modules.followup.application.dto.FollowUpDtos.FollowUpList;
import tz.healthcare.modules.followup.application.dto.FollowUpDtos.FollowUpView;
import tz.healthcare.modules.followup.application.dto.FollowUpDtos.PatientQuestion;
import tz.healthcare.modules.followup.application.dto.FollowUpDtos.QuestionDef;
import tz.healthcare.modules.followup.application.dto.FollowUpDtos.QuestionInput;
import tz.healthcare.modules.followup.application.dto.FollowUpDtos.ResponseView;
import tz.healthcare.modules.followup.application.dto.FollowUpDtos.ReviewView;
import tz.healthcare.modules.followup.application.dto.FollowUpDtos.ScheduleCommand;
import tz.healthcare.modules.followup.domain.enums.FollowUpStatus;
import tz.healthcare.modules.followup.domain.enums.QuestionType;
import tz.healthcare.modules.followup.domain.enums.ReviewAction;
import tz.healthcare.modules.followup.domain.model.CareEpisode;
import tz.healthcare.modules.followup.domain.model.FollowUp;
import tz.healthcare.modules.followup.domain.model.FollowUpResponse;
import tz.healthcare.modules.followup.domain.model.FollowUpReview;
import tz.healthcare.modules.followup.domain.model.StoredFollowUp;
import tz.healthcare.modules.followup.domain.repository.FollowUpRepository;
import tz.healthcare.shared.audit.AuditEntry;
import tz.healthcare.shared.audit.AuditOutcome;
import tz.healthcare.shared.audit.AuditRecorder;
import tz.healthcare.shared.crypto.FieldCipher;
import tz.healthcare.shared.error.DomainExceptions.Conflict;
import tz.healthcare.shared.error.DomainExceptions.Forbidden;
import tz.healthcare.shared.error.DomainExceptions.NotFound;
import tz.healthcare.shared.error.DomainExceptions.RuleViolation;
import tz.healthcare.shared.idempotency.IdempotencyKey;
import tz.healthcare.shared.ports.EncounterDirectory;
import tz.healthcare.shared.ports.EncounterDirectory.EncounterAccess;
import tz.healthcare.shared.ports.PatientDirectory;
import tz.healthcare.shared.ports.ProfessionalCatalogue;
import tz.healthcare.shared.ports.ProfessionalDirectory;
import tz.healthcare.shared.security.AccessMatrix;
import tz.healthcare.shared.security.Actor;
import tz.healthcare.shared.security.CurrentActor;
import tz.healthcare.shared.security.Permission;
import tz.healthcare.shared.validation.PlainText;

/**
 * Care episodes and follow-ups. Only the encounter's responsible, verified, current professional opens an episode, schedules
 * follow-ups and reviews answers; only the patient who booked the encounter answers, once, inside a window. The red flag
 * is computed here from the clinician's thresholds, never taken from the client. Who may see an encounter is decided by
 * the encounters module (one place). Threat model: docs/security/PHASE7A_THREAT_MODEL.md.
 */
@Service
public class FollowUpService {

	private static final JsonMapper JSON = JsonMapper.builder().build();
	private static final Pattern SCALE = Pattern.compile("^(10|[0-9])$");
	private static final int MAX_QUESTIONS = 10;
	private static final int MAX_FOLLOW_UPS = 10;
	private static final int MAX_PAGE = 100;
	private static final Duration MIN_LEAD = Duration.ofHours(1);
	private static final Duration MAX_LEAD = Duration.ofDays(180);

	private enum Reader { PROVIDER, PATIENT }

	private final FollowUpRepository repository;
	private final EncounterDirectory encounters;
	private final ProfessionalDirectory professionals;
	private final ProfessionalCatalogue catalogue;
	private final PatientDirectory patients;
	private final AuditRecorder audit;
	private final FieldCipher cipher;
	private final Clock clock = Clock.systemUTC();

	FollowUpService(FollowUpRepository repository, EncounterDirectory encounters, ProfessionalDirectory professionals,
			ProfessionalCatalogue catalogue, PatientDirectory patients, AuditRecorder audit, FieldCipher cipher) {
		this.repository = repository;
		this.encounters = encounters;
		this.professionals = professionals;
		this.catalogue = catalogue;
		this.patients = patients;
		this.audit = audit;
		this.cipher = cipher;
	}

	// ---- the clinician: episodes ----

	/** Opens the care episode of an encounter. There is one per encounter. */
	@Transactional("followupTx")
	public EpisodeView openEpisode(UUID encounterId, String title) {
		Actor actor = CurrentActor.require();
		Provider provider = provider(actor);
		String checked = text(title, 3, 100, "title");
		EncounterAccess access = encounters.find(actor, encounterId).filter(EncounterAccess::responsibleProfessional)
				.filter(a -> a.encounter().professionalId().equals(provider.professionalId()))
				.orElseThrow(FollowUpService::notFoundEncounter);
		var e = access.encounter();
		UUID id = UUID.randomUUID();
		Instant now = clock.instant();
		CareEpisode episode = new CareEpisode(id, encounterId, e.patientId(), e.subjectId(), e.subjectPublicId(),
				provider.professionalId(), e.facilityId(), cipher.encrypt(checked, titleContext(id)), now, null);
		if (!repository.insertEpisode(episode)) {
			throw new Conflict("This consultation already has a care episode.");
		}
		audit.record(AuditEntry.of("CARE_EPISODE_OPENED", AuditOutcome.SUCCESS, actor.userId(), "careEpisode", id.toString(),
				Map.of()));
		return episodeView(episode, List.of(), now);
	}

	@Transactional(value = "followupTx", readOnly = true)
	public EpisodeView episode(UUID id) {
		Actor actor = CurrentActor.require();
		Provider provider = provider(actor);
		CareEpisode episode = ownEpisode(actor, provider, id);
		return readEpisode(actor, episode);
	}

	@Transactional(value = "followupTx", readOnly = true)
	public EpisodeView episodeOfEncounter(UUID encounterId) {
		Actor actor = CurrentActor.require();
		Provider provider = provider(actor);
		CareEpisode episode = repository.findEpisodeByEncounter(encounterId)
				.filter(e -> e.professionalId().equals(provider.professionalId()))
				.orElseThrow(FollowUpService::notFoundEpisode);
		encounters.find(actor, encounterId).filter(EncounterAccess::responsibleProfessional)
				.orElseThrow(FollowUpService::notFoundEpisode);
		return readEpisode(actor, episode);
	}

	/** Closes an episode. Refused while a follow-up is waiting, due or has an answer that needs review. */
	@Transactional("followupTx")
	public EpisodeView close(UUID id) {
		Actor actor = CurrentActor.require();
		Provider provider = provider(actor);
		CareEpisode episode = ownEpisode(actor, provider, id);
		Instant now = clock.instant();
		if (!episode.open()) {
			throw new RuleViolation("This care episode is already closed.");
		}
		List<StoredFollowUp> all = repository.byEpisode(id);
		boolean pending = all.stream().map(s -> s.statusAt(now)).anyMatch(
				s -> s == FollowUpStatus.SCHEDULED || s == FollowUpStatus.DUE || s == FollowUpStatus.NEEDS_REVIEW);
		if (pending) {
			throw new RuleViolation("Cancel or finish the waiting follow-ups, and review flagged answers, before closing.");
		}
		if (!repository.insertClosure(id, provider.professionalId(), now)) {
			throw new RuleViolation("This care episode is already closed.");
		}
		audit.record(AuditEntry.of("CARE_EPISODE_CLOSED", AuditOutcome.SUCCESS, actor.userId(), "careEpisode", id.toString(),
				Map.of()));
		return episodeView(new CareEpisode(episode.id(), episode.encounterId(), episode.patientId(), episode.subjectId(),
				episode.subjectPublicId(), episode.professionalId(), episode.facilityId(), episode.titleEnc(), episode.openedAt(),
				now), all, now);
	}

	// ---- the clinician: follow-ups ----

	/** Schedules a follow-up in an open episode. The Idempotency-Key is required: a double tap must not schedule twice. */
	@Transactional("followupTx")
	public FollowUpView schedule(UUID episodeId, ScheduleCommand c, String idempotencyKey) {
		Actor actor = CurrentActor.require();
		Provider provider = provider(actor);
		String key = IdempotencyKey.validate(idempotencyKey);
		if (key == null) {
			throw new RuleViolation("An Idempotency-Key header is required.");
		}
		if (c == null || c.dueAt() == null) {
			throw new RuleViolation("The due time is required.");
		}
		List<QuestionDef> questions = checkedQuestions(c.questions());
		String questionsJson = JSON.writeValueAsString(questions);
		String requestHash = cipher.blindIndex("followup.schedule|" + episodeId + "|" + c.dueAt().toEpochMilli() + "|" + questionsJson);
		var prior = repository.findIdempotent(actor.userId(), key);
		if (prior.isPresent()) {
			IdempotencyKey.requireSameRequest(prior.get(), requestHash);
			StoredFollowUp existing = repository.findFollowUp(prior.get().resourceId())
					.filter(s -> s.episode().id().equals(episodeId)).orElseThrow(FollowUpService::notFoundEpisode);
			return followUpView(existing, clock.instant(), Reader.PROVIDER, true);
		}
		CareEpisode episode = ownEpisode(actor, provider, episodeId);
		Instant now = clock.instant();
		if (!episode.open()) {
			throw new RuleViolation("This care episode is closed.");
		}
		if (c.dueAt().isBefore(now.plus(MIN_LEAD)) || c.dueAt().isAfter(now.plus(MAX_LEAD))) {
			throw new RuleViolation("The follow-up must be due between 1 hour and 180 days from now.");
		}
		if (repository.countFollowUps(episodeId) >= MAX_FOLLOW_UPS) {
			throw new RuleViolation("This care episode already has the most follow-ups allowed.");
		}
		UUID id = UUID.randomUUID();
		FollowUp followUp = new FollowUp(id, episodeId, "IN_APP", c.dueAt(), questions.size(),
				cipher.encrypt(questionsJson, questionsContext(id)), actor.userId(), now);
		repository.insertFollowUp(followUp);
		repository.storeIdempotent(actor.userId(), key, requestHash, id, now);
		audit.record(AuditEntry.of("FOLLOW_UP_SCHEDULED", AuditOutcome.SUCCESS, actor.userId(), "followUp", id.toString(),
				Map.of("questions", String.valueOf(questions.size()))));
		return followUpView(new StoredFollowUp(followUp, episode, null, null, null), now, Reader.PROVIDER, true);
	}

	/** Withdraws a follow-up that has not been answered. */
	@Transactional("followupTx")
	public FollowUpView cancel(UUID id) {
		Actor actor = CurrentActor.require();
		Provider provider = provider(actor);
		StoredFollowUp stored = ownFollowUp(actor, provider, id);
		Instant now = clock.instant();
		FollowUpStatus status = stored.statusAt(now);
		if (status != FollowUpStatus.SCHEDULED && status != FollowUpStatus.DUE) {
			throw new RuleViolation("Only a follow-up that has not been answered can be cancelled.");
		}
		if (!repository.insertCancellation(id, provider.professionalId(), now)) {
			throw new RuleViolation("This follow-up was already cancelled.");
		}
		audit.record(AuditEntry.of("FOLLOW_UP_CANCELLED", AuditOutcome.SUCCESS, actor.userId(), "followUp", id.toString(),
				Map.of()));
		return followUpView(new StoredFollowUp(stored.followUp(), stored.episode(), null, null, now), now, Reader.PROVIDER, true);
	}

	/** Records what the clinician did after reading an answer. Once per follow-up. */
	@Transactional("followupTx")
	public FollowUpView review(UUID id, String action, String note) {
		Actor actor = CurrentActor.require();
		Provider provider = provider(actor);
		ReviewAction code = reviewAction(action);
		String checked = note == null || note.isBlank() ? null : text(note, 1, 500, "note");
		StoredFollowUp stored = ownFollowUp(actor, provider, id);
		Instant now = clock.instant();
		if (stored.response() == null || stored.cancelledAt() != null) {
			throw new RuleViolation("There is no answer to review.");
		}
		FollowUpReview review = new FollowUpReview(id, provider.professionalId(), code,
				checked == null ? null : cipher.encrypt(checked, noteContext(id)), now);
		if (!repository.insertReview(review)) {
			throw new RuleViolation("This answer was already reviewed.");
		}
		audit.record(AuditEntry.of("FOLLOW_UP_REVIEWED", AuditOutcome.SUCCESS, actor.userId(), "followUp", id.toString(),
				Map.of("action", code.name(), "redFlag", String.valueOf(stored.response().redFlag()))));
		return followUpView(new StoredFollowUp(stored.followUp(), stored.episode(), stored.response(), review, null), now,
				Reader.PROVIDER, true);
	}

	// ---- the patient ----

	/** Answers a follow-up. Once, from the due time until seven days after it, and only by the patient who booked. */
	@Transactional("followupTx")
	public FollowUpView respond(UUID id, List<Answer> answers) {
		Actor actor = CurrentActor.require();
		var patient = patientOf(actor, Permission.FOLLOW_UP_RESPOND_OWN);
		StoredFollowUp stored = repository.findFollowUp(id).orElseThrow(FollowUpService::notFound);
		requireBooker(actor, patient, stored);
		Instant now = clock.instant();
		switch (stored.statusAt(now)) {
			case DUE -> {
			}
			case SCHEDULED -> throw new RuleViolation("It is not time to answer yet.");
			case MISSED -> throw new RuleViolation("The time to answer this follow-up has passed.");
			default -> throw new RuleViolation("This follow-up was already answered or withdrawn.");
		}
		List<QuestionDef> questions = questions(stored.followUp());
		boolean flagged = checkAnswers(questions, answers);
		List<Answer> clean = new ArrayList<>();
		for (Answer a : answers) {
			clean.add(new Answer(a.questionId(), a.value() == null ? "" : a.value().strip()));
		}
		FollowUpResponse response = new FollowUpResponse(id, actor.userId(),
				cipher.encrypt(JSON.writeValueAsString(clean), answersContext(id)), flagged, now);
		if (!repository.insertResponse(response)) {
			throw new RuleViolation("This follow-up was already answered.");
		}
		audit.record(AuditEntry.of("FOLLOW_UP_RESPONDED", AuditOutcome.SUCCESS, actor.userId(), "followUp", id.toString(),
				Map.of("redFlag", String.valueOf(flagged))));
		return followUpView(new StoredFollowUp(stored.followUp(), stored.episode(), response, null, null), now, Reader.PATIENT, true);
	}

	// ---- reading ----

	@Transactional(value = "followupTx", readOnly = true)
	public FollowUpView get(UUID id) {
		Actor actor = CurrentActor.require();
		StoredFollowUp stored = repository.findFollowUp(id).orElseThrow(FollowUpService::notFound);
		EncounterAccess access = encounters.find(actor, stored.episode().encounterId()).orElseThrow(FollowUpService::notFound);
		Reader reader;
		if (access.responsibleProfessional()) {
			reader = Reader.PROVIDER;
			if (!stored.episode().professionalId().equals(access.encounter().professionalId())) {
				throw notFound();
			}
		}
		else if (access.patient()) {
			reader = Reader.PATIENT;
			requireBooker(actor, patientOf(actor, Permission.FOLLOW_UP_RESPOND_OWN), stored);
		}
		else {
			throw notFound();
		}
		audit.record(AuditEntry.of("FOLLOW_UP_READ", AuditOutcome.SUCCESS, actor.userId(), "followUp", id.toString(),
				Map.of("reader", reader.name())));
		return followUpView(stored, clock.instant(), reader, true);
	}

	/** The signed-in patient's follow-ups, for themselves and for dependants they still represent. */
	@Transactional(value = "followupTx", readOnly = true)
	public FollowUpList mine(String status, Integer size) {
		Actor actor = CurrentActor.require();
		var patient = patientOf(actor, Permission.FOLLOW_UP_RESPOND_OWN);
		FollowUpStatus wanted = status(status);
		int limit = limit(size);
		Instant now = clock.instant();
		List<FollowUpView> items = repository.byPatient(patient.patientId(), 200).stream()
				.filter(s -> s.episode().subjectId().equals(patient.patientId())
						|| patients.findDependant(patient.patientId(), s.episode().subjectId()).isPresent())
				.filter(s -> wanted == null || s.statusAt(now) == wanted).limit(limit)
				.map(s -> followUpView(s, now, Reader.PATIENT, false)).toList();
		audit.record(AuditEntry.of("FOLLOW_UP_LIST_READ", AuditOutcome.SUCCESS, actor.userId(), "followUp", null,
				Map.of("reader", "PATIENT", "count", String.valueOf(items.size()))));
		return new FollowUpList(items);
	}

	/** The follow-ups of the signed-in professional's own episodes. */
	@Transactional(value = "followupTx", readOnly = true)
	public FollowUpList assigned(String status, Integer size) {
		Actor actor = CurrentActor.require();
		Provider provider = provider(actor);
		FollowUpStatus wanted = status(status);
		int limit = limit(size);
		Instant now = clock.instant();
		List<FollowUpView> items = repository.byProfessional(provider.professionalId(), 200).stream()
				.filter(s -> wanted == null || s.statusAt(now) == wanted).limit(limit)
				.map(s -> followUpView(s, now, Reader.PROVIDER, false)).toList();
		audit.record(AuditEntry.of("FOLLOW_UP_LIST_READ", AuditOutcome.SUCCESS, actor.userId(), "followUp", null,
				Map.of("reader", "PROVIDER", "count", String.valueOf(items.size()))));
		return new FollowUpList(items);
	}

	// ---- who may do what ----

	private record Provider(UUID professionalId) {
	}

	/** A verified, current professional whose profession may manage follow-ups. The answer never says which test failed. */
	private Provider provider(Actor actor) {
		var ref = professionals.findByUser(actor.userId()).orElseThrow(FollowUpService::denied);
		var current = catalogue.findDiscoverable(List.of(ref.professionalId()), null).stream().findFirst()
				.orElseThrow(FollowUpService::denied);
		if (!AccessMatrix.of("PROFESSION:" + current.professionCode()).contains(Permission.FOLLOW_UP_MANAGE)) {
			throw denied();
		}
		return new Provider(current.professionalId());
	}

	private PatientDirectory.PatientRef patientOf(Actor actor, Permission needed) {
		if (!AccessMatrix.of("PATIENT").contains(needed)) {
			throw denied();
		}
		return patients.findByUser(actor.userId()).orElseThrow(FollowUpService::denied);
	}

	/** The episode, only for the professional who owns it and is still the encounter's responsible professional. */
	private CareEpisode ownEpisode(Actor actor, Provider provider, UUID id) {
		CareEpisode episode = repository.findEpisode(id).filter(e -> e.professionalId().equals(provider.professionalId()))
				.orElseThrow(FollowUpService::notFoundEpisode);
		encounters.find(actor, episode.encounterId()).filter(EncounterAccess::responsibleProfessional)
				.orElseThrow(FollowUpService::notFoundEpisode);
		return episode;
	}

	private StoredFollowUp ownFollowUp(Actor actor, Provider provider, UUID id) {
		StoredFollowUp stored = repository.findFollowUp(id).filter(s -> s.episode().professionalId().equals(provider.professionalId()))
				.orElseThrow(FollowUpService::notFound);
		encounters.find(actor, stored.episode().encounterId()).filter(EncounterAccess::responsibleProfessional)
				.orElseThrow(FollowUpService::notFound);
		return stored;
	}

	/** The patient who booked the encounter, for themselves or for a dependant whose authority is in force. */
	private void requireBooker(Actor actor, PatientDirectory.PatientRef patient, StoredFollowUp stored) {
		EncounterAccess access = encounters.find(actor, stored.episode().encounterId()).filter(EncounterAccess::patient)
				.orElseThrow(FollowUpService::notFound);
		if (!access.encounter().patientId().equals(patient.patientId())) {
			throw notFound();
		}
		UUID subject = stored.episode().subjectId();
		if (!subject.equals(patient.patientId()) && patients.findDependant(patient.patientId(), subject).isEmpty()) {
			throw notFound();
		}
	}

	// ---- rules ----

	private static List<QuestionDef> checkedQuestions(List<QuestionInput> given) {
		if (given == null || given.isEmpty() || given.size() > MAX_QUESTIONS) {
			throw new RuleViolation("A follow-up has 1 to " + MAX_QUESTIONS + " questions.");
		}
		List<QuestionDef> out = new ArrayList<>();
		for (QuestionInput q : given) {
			if (q == null) {
				throw new RuleViolation("A question is empty.");
			}
			QuestionType type = type(q.type());
			String flagOn = q.redFlagOn();
			Integer atLeast = q.redFlagAtLeast();
			switch (type) {
				case YES_NO -> {
					if (atLeast != null || (flagOn != null && !flagOn.equals("YES") && !flagOn.equals("NO"))) {
						throw new RuleViolation("A yes or no question can flag on YES or on NO only.");
					}
				}
				case SCALE_0_10 -> {
					if (flagOn != null || (atLeast != null && (atLeast < 0 || atLeast > 10))) {
						throw new RuleViolation("A scale question can flag at a value from 0 to 10 only.");
					}
				}
				case SHORT_TEXT -> {
					if (flagOn != null || atLeast != null) {
						throw new RuleViolation("A free-text question cannot flag: answers in words are not analysed.");
					}
				}
			}
			out.add(new QuestionDef("q" + (out.size() + 1), text(q.text(), 3, 200, "question"), type.name(), flagOn, atLeast));
		}
		return out;
	}

	/** Checks every answer against its question and returns whether any crossed the clinician's threshold. */
	private static boolean checkAnswers(List<QuestionDef> questions, List<Answer> answers) {
		if (answers == null || answers.size() != questions.size()) {
			throw new RuleViolation("Answer every question.");
		}
		Map<String, QuestionDef> byId = new java.util.HashMap<>();
		questions.forEach(q -> byId.put(q.id(), q));
		Set<String> seen = new HashSet<>();
		boolean flagged = false;
		for (Answer a : answers) {
			if (a == null || a.questionId() == null || !byId.containsKey(a.questionId()) || !seen.add(a.questionId())) {
				throw new RuleViolation("An answer does not match a question.");
			}
			QuestionDef q = byId.get(a.questionId());
			String value = a.value() == null ? "" : a.value().strip();
			switch (QuestionType.valueOf(q.type())) {
				case YES_NO -> {
					if (!value.equals("YES") && !value.equals("NO")) {
						throw new RuleViolation("A yes or no question is answered with YES or NO.");
					}
					flagged |= value.equals(q.redFlagOn());
				}
				case SCALE_0_10 -> {
					if (!SCALE.matcher(value).matches()) {
						throw new RuleViolation("A scale question is answered with a whole number from 0 to 10.");
					}
					flagged |= q.redFlagAtLeast() != null && Integer.parseInt(value) >= q.redFlagAtLeast();
				}
				case SHORT_TEXT -> {
					if (value.length() > 300) {
						throw new RuleViolation("An answer in words can be at most 300 characters.");
					}
					PlainText.checkClinical(value);
				}
			}
		}
		return flagged;
	}

	private static String text(String value, int min, int max, String what) {
		if (value == null || value.isBlank()) {
			throw new RuleViolation("The " + what + " is required.");
		}
		String checked = PlainText.checkClinical(value.strip());
		if (checked.length() < min || checked.length() > max) {
			throw new RuleViolation("The " + what + " must be " + min + " to " + max + " characters.");
		}
		return checked;
	}

	private static QuestionType type(String value) {
		try {
			return QuestionType.valueOf(value);
		}
		catch (IllegalArgumentException | NullPointerException ex) {
			throw new RuleViolation("The type of a question is not recognised.");
		}
	}

	private static ReviewAction reviewAction(String value) {
		try {
			return ReviewAction.valueOf(value);
		}
		catch (IllegalArgumentException | NullPointerException ex) {
			throw new RuleViolation("The action is not recognised.");
		}
	}

	private static FollowUpStatus status(String value) {
		if (value == null) {
			return null;
		}
		try {
			return FollowUpStatus.valueOf(value);
		}
		catch (IllegalArgumentException ex) {
			throw new RuleViolation("The status is not recognised.");
		}
	}

	private static int limit(Integer size) {
		int limit = size == null ? 50 : size;
		if (limit < 1 || limit > MAX_PAGE) {
			throw new RuleViolation("The page size must be 1 to " + MAX_PAGE + ".");
		}
		return limit;
	}

	// ---- views ----

	private EpisodeView readEpisode(Actor actor, CareEpisode episode) {
		Instant now = clock.instant();
		List<StoredFollowUp> all = repository.byEpisode(episode.id());
		audit.record(AuditEntry.of("CARE_EPISODE_READ", AuditOutcome.SUCCESS, actor.userId(), "careEpisode",
				episode.id().toString(), Map.of("count", String.valueOf(all.size()))));
		return episodeView(episode, all, now);
	}

	private EpisodeView episodeView(CareEpisode e, List<StoredFollowUp> followUps, Instant now) {
		return new EpisodeView(e.id(), e.encounterId(), e.open() ? "OPEN" : "CLOSED", title(e), e.subjectPublicId(), e.openedAt(),
				e.closedAt(), followUps.stream().map(s -> followUpView(s, now, Reader.PROVIDER, false)).toList());
	}

	private FollowUpView followUpView(StoredFollowUp s, Instant now, Reader reader, boolean detail) {
		FollowUpStatus status = s.statusAt(now);
		FollowUp f = s.followUp();
		boolean provider = reader == Reader.PROVIDER;
		List<?> questions = null;
		ResponseView response = null;
		ReviewView review = null;
		if (detail) {
			List<QuestionDef> all = questions(f);
			if (provider) {
				questions = all;
			}
			else if (status != FollowUpStatus.SCHEDULED && status != FollowUpStatus.CANCELLED) {
				// The patient sees the questions once they are due, and never the clinician's thresholds.
				questions = all.stream().map(q -> new PatientQuestion(q.id(), q.text(), q.type())).toList();
			}
			if (s.response() != null) {
				List<Answer> answers = JSON.readValue(cipher.decrypt(s.response().answersEnc(), answersContext(f.id())),
						new TypeReference<List<Answer>>() {
						});
				response = new ResponseView(answers, s.response().respondedAt());
			}
			if (s.review() != null) {
				String note = s.review().noteEnc() == null ? null : cipher.decrypt(s.review().noteEnc(), noteContext(f.id()));
				// The patient is told that a clinician has looked and what the next step is, never the clinician's note.
				review = new ReviewView(s.review().action().name(), provider ? note : null, s.review().reviewedAt());
			}
		}
		boolean flagged = s.response() != null && s.response().redFlag();
		return new FollowUpView(f.id(), f.episodeId(), status.name(), f.dueAt(), s.answerBy(), f.channel(),
				s.episode().subjectPublicId(), title(s.episode()), questions, response, provider ? (Boolean) flagged : null,
				provider ? null : (Boolean) flagged, review);
	}

	private List<QuestionDef> questions(FollowUp f) {
		return JSON.readValue(cipher.decrypt(f.questionsEnc(), questionsContext(f.id())), new TypeReference<List<QuestionDef>>() {
		});
	}

	private String title(CareEpisode e) {
		return cipher.decrypt(e.titleEnc(), titleContext(e.id()));
	}

	/** Each ciphertext is bound to its own row, so it cannot be copied to another row and still be read. */
	private static String titleContext(UUID episodeId) {
		return "followup.title|" + episodeId;
	}

	private static String questionsContext(UUID followUpId) {
		return "followup.questions|" + followUpId;
	}

	private static String answersContext(UUID followUpId) {
		return "followup.answers|" + followUpId;
	}

	private static String noteContext(UUID followUpId) {
		return "followup.note|" + followUpId;
	}

	private static Forbidden denied() {
		return new Forbidden("Access is denied.");
	}

	private static NotFound notFound() {
		return new NotFound("Follow-up not found.");
	}

	private static NotFound notFoundEpisode() {
		return new NotFound("Care episode not found.");
	}

	private static NotFound notFoundEncounter() {
		return new NotFound("Consultation not found.");
	}
}
