package tz.healthcare.modules.nursing.application.service;

import java.time.Clock;
import java.time.Instant;
import java.util.ArrayList;
import java.util.List;
import java.util.Map;
import java.util.Set;
import java.util.UUID;

import org.springframework.stereotype.Service;
import org.springframework.transaction.annotation.Transactional;

import tz.healthcare.modules.nursing.application.dto.NursingDtos.Content;
import tz.healthcare.modules.nursing.application.dto.NursingDtos.ItemView;
import tz.healthcare.modules.nursing.application.dto.NursingDtos.PublishedView;
import tz.healthcare.modules.nursing.application.dto.NursingDtos.ReviewView;
import tz.healthcare.modules.nursing.domain.enums.DefinitionStatus;
import tz.healthcare.modules.nursing.domain.model.ProcedureDefinition;
import tz.healthcare.modules.nursing.domain.model.ProcedureItem;
import tz.healthcare.modules.nursing.domain.repository.ProcedureRepository;
import tz.healthcare.shared.audit.AuditEntry;
import tz.healthcare.shared.audit.AuditOutcome;
import tz.healthcare.shared.audit.AuditRecorder;
import tz.healthcare.shared.error.DomainExceptions.Conflict;
import tz.healthcare.shared.error.DomainExceptions.Forbidden;
import tz.healthcare.shared.error.DomainExceptions.NotFound;
import tz.healthcare.shared.error.DomainExceptions.RuleViolation;
import tz.healthcare.shared.security.Actor;
import tz.healthcare.shared.security.CurrentActor;
import tz.healthcare.shared.security.Permission;
import tz.healthcare.shared.validation.PlainText;

/**
 * The controlled catalogue of nursing procedures. Clinical reviewers write drafts; a different reviewer publishes them;
 * a published version never changes. Anyone signed in reads what is published. Threat model:
 * docs/security/PHASE4B_THREAT_MODEL.md.
 */
@Service
public class ProcedureCatalogueService {

	private static final Set<String> PROFESSIONS = Set.of("NURSE", "MIDWIFE");
	private static final Set<String> MODES = Set.of("FACILITY", "HOME_VISIT");
	private static final Set<String> KINDS = Set.of("EQUIPMENT", "CONSUMABLE", "MEDICATION");
	private static final Set<String> RESPONSIBLE = Set.of("PROVIDER", "PATIENT", "FACILITY");
	private static final int MAX_ITEMS = 40;
	private static final int MAX_LIST = 100;

	private final ProcedureRepository repository;
	private final AuditRecorder audit;
	private final Clock clock = Clock.systemUTC();

	ProcedureCatalogueService(ProcedureRepository repository, AuditRecorder audit) {
		this.repository = repository;
		this.audit = audit;
	}

	// ---- reviewers ----

	/** Starts a draft: version 1 for a new code, the next version for a code that already has one. */
	@Transactional("nursingTx")
	public ReviewView createDraft(String code, Content content) {
		Actor actor = require(Permission.SERVICE_CATALOGUE_AUTHOR);
		String checkedCode = code(code);
		ProcedureDefinition d = build(UUID.randomUUID(), checkedCode, repository.nextVersion(checkedCode),
				DefinitionStatus.DRAFT, content, actor.userId(), null, clock.instant(), null);
		repository.insertDraft(d);
		audit.record(AuditEntry.of("PROCEDURE_DRAFT_CREATED", AuditOutcome.SUCCESS, actor.userId(), "procedure_definition",
				d.id().toString(), Map.of("code", d.code(), "version", String.valueOf(d.version()))));
		return ReviewView.of(d, actor.userId());
	}

	/** Changes a draft. Only its author may; a published or retired version cannot be changed at all. */
	@Transactional("nursingTx")
	public ReviewView updateDraft(UUID id, Content content) {
		Actor actor = require(Permission.SERVICE_CATALOGUE_AUTHOR);
		ProcedureDefinition current = repository.lock(id).orElseThrow(ProcedureCatalogueService::notFound);
		if (current.status() != DefinitionStatus.DRAFT) {
			throw new RuleViolation("Only a draft can be changed. Start a new version instead.");
		}
		if (!current.authorUserId().equals(actor.userId())) {
			throw new Forbidden("Only the author can change a draft.");
		}
		Instant now = clock.instant();
		ProcedureDefinition d = build(id, current.code(), current.version(), DefinitionStatus.DRAFT, content,
				current.authorUserId(), null, current.createdAt(), now);
		if (!repository.replaceDraft(d)) {
			throw new Conflict("The draft changed. Reload and try again.");
		}
		audit.record(AuditEntry.of("PROCEDURE_DRAFT_UPDATED", AuditOutcome.SUCCESS, actor.userId(), "procedure_definition",
				id.toString(), Map.of("code", d.code(), "version", String.valueOf(d.version()))));
		return ReviewView.of(repository.find(id).orElseThrow(ProcedureCatalogueService::notFound), actor.userId());
	}

	/**
	 * Publishes a draft. The approver must be someone other than the author. The previous published version of the code,
	 * if any, is retired in the same transaction; the definition row is locked, so two approvals take turns.
	 */
	@Transactional("nursingTx")
	public ReviewView approve(UUID id) {
		Actor actor = require(Permission.SERVICE_CATALOGUE_APPROVE);
		ProcedureDefinition d = repository.lock(id).orElseThrow(ProcedureCatalogueService::notFound);
		if (d.status() != DefinitionStatus.DRAFT) {
			throw new RuleViolation("Only a draft can be approved.");
		}
		if (d.authorUserId().equals(actor.userId())) {
			throw new Forbidden("A reviewer cannot approve their own draft.");
		}
		requireComplete(d);
		Instant now = clock.instant();
		int retired = repository.retirePublished(d.code(), now);
		if (!repository.publish(id, actor.userId(), now)) {
			throw new Conflict("The draft changed. Reload and try again.");
		}
		audit.record(AuditEntry.of("PROCEDURE_PUBLISHED", AuditOutcome.SUCCESS, actor.userId(), "procedure_definition",
				id.toString(), Map.of("code", d.code(), "version", String.valueOf(d.version()), "retiredPrevious",
						String.valueOf(retired))));
		return ReviewView.of(repository.find(id).orElseThrow(ProcedureCatalogueService::notFound), actor.userId());
	}

	/** Takes a published version out of use. Records already made keep the version they were made under. */
	@Transactional("nursingTx")
	public ReviewView retire(UUID id) {
		Actor actor = require(Permission.SERVICE_CATALOGUE_APPROVE);
		ProcedureDefinition d = repository.lock(id).orElseThrow(ProcedureCatalogueService::notFound);
		if (d.status() != DefinitionStatus.PUBLISHED) {
			throw new RuleViolation("Only a published version can be retired.");
		}
		if (!repository.retire(id, clock.instant())) {
			throw new Conflict("The version changed. Reload and try again.");
		}
		audit.record(AuditEntry.of("PROCEDURE_RETIRED", AuditOutcome.SUCCESS, actor.userId(), "procedure_definition",
				id.toString(), Map.of("code", d.code(), "version", String.valueOf(d.version()))));
		return ReviewView.of(repository.find(id).orElseThrow(ProcedureCatalogueService::notFound), actor.userId());
	}

	@Transactional(value = "nursingTx", readOnly = true)
	public List<ReviewView> listForReview(String status, Integer size) {
		Actor actor = requireReviewer();
		DefinitionStatus wanted = null;
		if (status != null) {
			try {
				wanted = DefinitionStatus.valueOf(status);
			}
			catch (IllegalArgumentException ex) {
				throw new RuleViolation("The status is not recognised.");
			}
		}
		int limit = size == null ? 50 : size;
		if (limit < 1 || limit > MAX_LIST) {
			throw new RuleViolation("The page size must be 1 to " + MAX_LIST + ".");
		}
		return repository.list(wanted, limit).stream().map(d -> ReviewView.of(d, actor.userId())).toList();
	}

	@Transactional(value = "nursingTx", readOnly = true)
	public ReviewView getForReview(UUID id) {
		Actor actor = requireReviewer();
		return ReviewView.of(repository.find(id).orElseThrow(ProcedureCatalogueService::notFound), actor.userId());
	}

	// ---- everyone signed in: published content only ----

	@Transactional(value = "nursingTx", readOnly = true)
	public List<PublishedView> published() {
		return repository.list(DefinitionStatus.PUBLISHED, MAX_LIST).stream()
				.map(d -> repository.find(d.id()).orElseThrow()).map(PublishedView::of).toList();
	}

	@Transactional(value = "nursingTx", readOnly = true)
	public PublishedView publishedByCode(String code) {
		return repository.findPublishedByCode(code(code)).map(PublishedView::of)
				.orElseThrow(() -> new NotFound("Procedure not found."));
	}

	// ---- validation ----

	private ProcedureDefinition build(UUID id, String code, int version, DefinitionStatus status, Content c, UUID author,
			UUID approver, Instant createdAt, Instant updatedAt) {
		if (c == null) {
			throw new RuleViolation("The procedure details are required.");
		}
		List<String> professions = set(c.authorizedProfessions(), PROFESSIONS, "profession");
		List<String> modes = set(c.locationModes(), MODES, "delivery mode");
		if (c.expectedMinutes() < 5 || c.expectedMinutes() > 240) {
			throw new RuleViolation("The expected duration must be 5 to 240 minutes.");
		}
		List<ItemView> given = c.items() == null ? List.of() : c.items();
		if (given.size() > MAX_ITEMS) {
			throw new RuleViolation("A procedure can list at most " + MAX_ITEMS + " items.");
		}
		List<ProcedureItem> items = new ArrayList<>();
		for (ItemView i : given) {
			if (i == null || i.name() == null || i.name().isBlank()) {
				throw new RuleViolation("Every item needs a name.");
			}
			if (!KINDS.contains(i.kind()) || !RESPONSIBLE.contains(i.responsible())) {
				throw new RuleViolation("An item's kind or who supplies it is not recognised.");
			}
			items.add(new ProcedureItem(text(i.name(), 120, true, "item name"), i.kind(), i.responsible(),
					text(i.note(), 300, false, "item note")));
		}
		// A medicine the patient supplies is allowed only when the procedure needs a prescription (PRD section 10).
		boolean patientMedicine = items.stream().anyMatch(i -> i.kind().equals("MEDICATION") && i.responsible().equals("PATIENT"));
		if (patientMedicine && !c.requiresPrescription()) {
			throw new RuleViolation("A medicine supplied by the patient needs a procedure that requires a prescription.");
		}
		Instant updated = updatedAt == null ? createdAt : updatedAt;
		return new ProcedureDefinition(id, code, version, status, text(c.name(), 120, true, "name"),
				text(c.summary(), 500, true, "summary"), professions, modes, c.expectedMinutes(), c.requiresPrescription(),
				c.requiresReferral(), text(c.prerequisites(), 2000, false, "prerequisites"),
				text(c.exclusionCriteria(), 2000, false, "exclusion criteria"),
				text(c.escalationInstructions(), 2000, false, "escalation instructions"),
				text(c.infectionPrevention(), 2000, false, "infection prevention"),
				text(c.wasteDisposal(), 2000, false, "waste disposal"),
				text(c.postProcedureInstructions(), 2000, false, "post-procedure instructions"),
				text(c.documentationTemplate(), 4000, false, "documentation template"), items, author, approver, createdAt,
				updated, null);
	}

	/** A draft may be saved half-finished; it cannot be published until every safety section is written. */
	private static void requireComplete(ProcedureDefinition d) {
		if (d.escalationInstructions().isBlank() || d.infectionPrevention().isBlank() || d.wasteDisposal().isBlank()
				|| d.postProcedureInstructions().isBlank()) {
			throw new RuleViolation("Escalation instructions, infection prevention, waste disposal and post-procedure "
					+ "instructions must all be written before a procedure can be published.");
		}
		if (d.authorizedProfessions().isEmpty() || d.locationModes().isEmpty()) {
			throw new RuleViolation("Name at least one profession and one delivery mode before publishing.");
		}
	}

	private static List<String> set(List<String> values, Set<String> allowed, String what) {
		if (values == null) {
			return List.of();
		}
		List<String> out = new ArrayList<>();
		for (String v : values) {
			if (v == null || !allowed.contains(v)) {
				throw new RuleViolation("A " + what + " is not recognised.");
			}
			if (!out.contains(v)) {
				out.add(v);
			}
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

	private static String code(String code) {
		if (code == null || !code.matches("^[A-Z][A-Z0-9_]{2,39}$")) {
			throw new RuleViolation("The procedure code is not valid.");
		}
		return code;
	}

	private static Actor require(Permission permission) {
		Actor actor = CurrentActor.require();
		if (!actor.can(permission)) {
			throw new Forbidden("Access is denied.");
		}
		return actor;
	}

	private static Actor requireReviewer() {
		Actor actor = CurrentActor.require();
		if (!actor.can(Permission.SERVICE_CATALOGUE_AUTHOR) && !actor.can(Permission.SERVICE_CATALOGUE_APPROVE)) {
			throw new Forbidden("Access is denied.");
		}
		return actor;
	}

	private static NotFound notFound() {
		return new NotFound("Procedure not found.");
	}
}
