package tz.healthcare.modules.nursing.infrastructure.persistence.adapter;

import java.sql.ResultSet;
import java.sql.SQLException;
import java.sql.Timestamp;
import java.time.Instant;
import java.util.ArrayList;
import java.util.Arrays;
import java.util.List;
import java.util.Optional;
import java.util.UUID;

import org.springframework.beans.factory.annotation.Qualifier;
import org.springframework.dao.DuplicateKeyException;
import org.springframework.jdbc.core.simple.JdbcClient;
import org.springframework.stereotype.Repository;

import tz.healthcare.modules.nursing.domain.enums.DefinitionStatus;
import tz.healthcare.modules.nursing.domain.enums.ProcedureOutcome;
import tz.healthcare.modules.nursing.domain.model.ProcedureDefinition;
import tz.healthcare.modules.nursing.domain.model.ProcedureItem;
import tz.healthcare.modules.nursing.domain.model.ProcedureRecord;
import tz.healthcare.modules.nursing.domain.repository.ProcedureRepository;
import tz.healthcare.shared.error.DomainExceptions.Conflict;
import tz.healthcare.shared.idempotency.IdempotencyKey;

/** Procedure definitions and records on the nursing module's own database role. All values are bound parameters. */
@Repository
class JdbcProcedureRepository implements ProcedureRepository {

	private static final String COLUMNS = """
			id, code, version, status, name, summary, array_to_string(authorized_professions, ',') AS professions,
			array_to_string(location_modes, ',') AS modes, expected_minutes, requires_prescription, requires_referral,
			prerequisites, exclusion_criteria, escalation_instructions, infection_prevention, waste_disposal,
			post_procedure_instructions, documentation_template, author_user_id, approved_by_user_id, created_at,
			updated_at, published_at""";
	private static final String RECORD_COLUMNS = """
			id, encounter_id, definition_id, definition_code, definition_version, professional_id, author_name, outcome,
			suitability_checked, equipment_checked, prescription_verified, patient_items_verified, waste_disposed,
			instructions_given, note_enc, signed_at""";

	private final JdbcClient jdbc;

	JdbcProcedureRepository(@Qualifier("nursingJdbc") JdbcClient jdbc) {
		this.jdbc = jdbc;
	}

	@Override
	public Optional<IdempotencyKey.Stored> findIdempotent(UUID userId, String key) {
		return jdbc.sql("SELECT request_hash, resource_id FROM nursing.idempotency_keys WHERE user_id = :u AND idem_key = :k")
				.param("u", userId).param("k", key)
				.query((rs, n) -> new IdempotencyKey.Stored(rs.getString("request_hash"), rs.getObject("resource_id", UUID.class)))
				.optional();
	}

	@Override
	public void storeIdempotent(UUID userId, String key, String requestHash, UUID resourceId, Instant at) {
		try {
			jdbc.sql("INSERT INTO nursing.idempotency_keys (user_id, idem_key, request_hash, resource_id, created_at) "
					+ "VALUES (:u, :k, :h, :r, :at)").param("u", userId).param("k", key).param("h", requestHash)
					.param("r", resourceId).param("at", Timestamp.from(at)).update();
		}
		catch (DuplicateKeyException ex) {
			throw new Conflict("The same request is already being processed. Retry shortly.");
		}
	}

	// ---- definitions ----

	@Override
	public void insertDraft(ProcedureDefinition d) {
		try {
			jdbc.sql("""
					INSERT INTO nursing.procedure_definitions (id, code, version, status, name, summary, authorized_professions,
					    location_modes, expected_minutes, requires_prescription, requires_referral, prerequisites,
					    exclusion_criteria, escalation_instructions, infection_prevention, waste_disposal,
					    post_procedure_instructions, documentation_template, author_user_id, created_at, updated_at)
					VALUES (:id, :code, :version, 'DRAFT', :name, :summary, string_to_array(:professions, ','),
					    string_to_array(:modes, ','), :minutes, :rx, :referral, :prerequisites, :exclusions, :escalation,
					    :infection, :waste, :post, :template, :author, :at, :at)""")
					.param("id", d.id()).param("code", d.code()).param("version", d.version()).params(content(d))
					.param("author", d.authorUserId()).param("at", Timestamp.from(d.createdAt())).update();
		}
		catch (DuplicateKeyException ex) {
			throw new Conflict("This procedure already has a draft. Change that one.");
		}
		insertItems(d);
	}

	@Override
	public boolean replaceDraft(ProcedureDefinition d) {
		int updated = jdbc.sql("""
				UPDATE nursing.procedure_definitions SET name = :name, summary = :summary,
				    authorized_professions = string_to_array(:professions, ','), location_modes = string_to_array(:modes, ','),
				    expected_minutes = :minutes, requires_prescription = :rx, requires_referral = :referral,
				    prerequisites = :prerequisites, exclusion_criteria = :exclusions, escalation_instructions = :escalation,
				    infection_prevention = :infection, waste_disposal = :waste, post_procedure_instructions = :post,
				    documentation_template = :template, updated_at = :at
				WHERE id = :id AND status = 'DRAFT'""")
				.param("id", d.id()).params(content(d)).param("at", Timestamp.from(d.updatedAt())).update();
		if (updated != 1) {
			return false;
		}
		jdbc.sql("DELETE FROM nursing.procedure_items WHERE definition_id = :id").param("id", d.id()).update();
		insertItems(d);
		return true;
	}

	private java.util.Map<String, Object> content(ProcedureDefinition d) {
		java.util.Map<String, Object> m = new java.util.HashMap<>();
		m.put("name", d.name());
		m.put("summary", d.summary());
		m.put("professions", String.join(",", d.authorizedProfessions()));
		m.put("modes", String.join(",", d.locationModes()));
		m.put("minutes", d.expectedMinutes());
		m.put("rx", d.requiresPrescription());
		m.put("referral", d.requiresReferral());
		m.put("prerequisites", d.prerequisites());
		m.put("exclusions", d.exclusionCriteria());
		m.put("escalation", d.escalationInstructions());
		m.put("infection", d.infectionPrevention());
		m.put("waste", d.wasteDisposal());
		m.put("post", d.postProcedureInstructions());
		m.put("template", d.documentationTemplate());
		return m;
	}

	private void insertItems(ProcedureDefinition d) {
		int position = 0;
		for (ProcedureItem item : d.items()) {
			jdbc.sql("INSERT INTO nursing.procedure_items (definition_id, position, name, kind, responsible, note) "
					+ "VALUES (:d, :p, :name, :kind, :responsible, :note)").param("d", d.id()).param("p", position++)
					.param("name", item.name()).param("kind", item.kind()).param("responsible", item.responsible())
					.param("note", item.note()).update();
		}
	}

	@Override
	public Optional<ProcedureDefinition> find(UUID id) {
		return jdbc.sql("SELECT " + COLUMNS + " FROM nursing.procedure_definitions WHERE id = :id").param("id", id)
				.query((rs, n) -> definition(rs, List.of())).optional().map(this::withItems);
	}

	@Override
	public Optional<ProcedureDefinition> lock(UUID id) {
		return jdbc.sql("SELECT " + COLUMNS + " FROM nursing.procedure_definitions WHERE id = :id FOR UPDATE")
				.param("id", id).query((rs, n) -> definition(rs, List.of())).optional().map(this::withItems);
	}

	@Override
	public int nextVersion(String code) {
		return jdbc.sql("SELECT coalesce(max(version), 0) + 1 FROM nursing.procedure_definitions WHERE code = :c")
				.param("c", code).query(Integer.class).single();
	}

	@Override
	public Optional<ProcedureDefinition> findPublishedByCode(String code) {
		return jdbc.sql("SELECT " + COLUMNS + " FROM nursing.procedure_definitions WHERE code = :c AND status = 'PUBLISHED'")
				.param("c", code).query((rs, n) -> definition(rs, List.of())).optional().map(this::withItems);
	}

	@Override
	public List<ProcedureDefinition> list(DefinitionStatus status, int limit) {
		return jdbc.sql("SELECT " + COLUMNS + " FROM nursing.procedure_definitions WHERE (CAST(:s AS varchar) IS NULL OR status = :s) "
				+ "ORDER BY code, version DESC LIMIT :limit").param("s", status == null ? null : status.name())
				.param("limit", limit).query((rs, n) -> definition(rs, List.of())).list();
	}

	@Override
	public int retirePublished(String code, Instant at) {
		return jdbc.sql("UPDATE nursing.procedure_definitions SET status = 'RETIRED', retired_at = :at, updated_at = :at "
				+ "WHERE code = :c AND status = 'PUBLISHED'").param("c", code).param("at", Timestamp.from(at)).update();
	}

	@Override
	public boolean publish(UUID id, UUID approverUserId, Instant at) {
		return jdbc.sql("UPDATE nursing.procedure_definitions SET status = 'PUBLISHED', approved_by_user_id = :a, "
				+ "published_at = :at, updated_at = :at WHERE id = :id AND status = 'DRAFT'")
				.param("id", id).param("a", approverUserId).param("at", Timestamp.from(at)).update() == 1;
	}

	@Override
	public boolean retire(UUID id, Instant at) {
		return jdbc.sql("UPDATE nursing.procedure_definitions SET status = 'RETIRED', retired_at = :at, updated_at = :at "
				+ "WHERE id = :id AND status = 'PUBLISHED'").param("id", id).param("at", Timestamp.from(at)).update() == 1;
	}

	private ProcedureDefinition withItems(ProcedureDefinition d) {
		List<ProcedureItem> items = jdbc.sql("SELECT name, kind, responsible, note FROM nursing.procedure_items "
				+ "WHERE definition_id = :d ORDER BY position").param("d", d.id())
				.query((rs, n) -> new ProcedureItem(rs.getString("name"), rs.getString("kind"), rs.getString("responsible"),
						rs.getString("note"))).list();
		return new ProcedureDefinition(d.id(), d.code(), d.version(), d.status(), d.name(), d.summary(),
				d.authorizedProfessions(), d.locationModes(), d.expectedMinutes(), d.requiresPrescription(),
				d.requiresReferral(), d.prerequisites(), d.exclusionCriteria(), d.escalationInstructions(),
				d.infectionPrevention(), d.wasteDisposal(), d.postProcedureInstructions(), d.documentationTemplate(), items,
				d.authorUserId(), d.approvedByUserId(), d.createdAt(), d.updatedAt(), d.publishedAt());
	}

	private static ProcedureDefinition definition(ResultSet rs, List<ProcedureItem> items) throws SQLException {
		Timestamp published = rs.getTimestamp("published_at");
		return new ProcedureDefinition(rs.getObject("id", UUID.class), rs.getString("code"), rs.getInt("version"),
				DefinitionStatus.valueOf(rs.getString("status")), rs.getString("name"), rs.getString("summary"),
				split(rs.getString("professions")), split(rs.getString("modes")), rs.getInt("expected_minutes"),
				rs.getBoolean("requires_prescription"), rs.getBoolean("requires_referral"), rs.getString("prerequisites"),
				rs.getString("exclusion_criteria"), rs.getString("escalation_instructions"),
				rs.getString("infection_prevention"), rs.getString("waste_disposal"),
				rs.getString("post_procedure_instructions"), rs.getString("documentation_template"), items,
				rs.getObject("author_user_id", UUID.class), rs.getObject("approved_by_user_id", UUID.class),
				rs.getTimestamp("created_at").toInstant(), rs.getTimestamp("updated_at").toInstant(),
				published == null ? null : published.toInstant());
	}

	private static List<String> split(String joined) {
		return joined == null || joined.isEmpty() ? new ArrayList<>() : new ArrayList<>(Arrays.asList(joined.split(",")));
	}

	// ---- records ----

	@Override
	public void insertRecord(ProcedureRecord r) {
		try {
			jdbc.sql("""
					INSERT INTO nursing.procedure_records (id, encounter_id, definition_id, definition_code, definition_version,
					    professional_id, author_name, outcome, suitability_checked, equipment_checked, prescription_verified,
					    patient_items_verified, waste_disposed, instructions_given, note_enc, signed_at)
					VALUES (:id, :encounter, :definition, :code, :version, :professional, :authorName, :outcome, :suitability,
					    :equipment, :prescription, :patientItems, :waste, :instructions, :note, :at)""")
					.param("id", r.id()).param("encounter", r.encounterId()).param("definition", r.definitionId())
					.param("code", r.definitionCode()).param("version", r.definitionVersion())
					.param("professional", r.professionalId()).param("authorName", r.authorName())
					.param("outcome", r.outcome().name()).param("suitability", r.suitabilityChecked())
					.param("equipment", r.equipmentChecked()).param("prescription", r.prescriptionVerified())
					.param("patientItems", r.patientItemsVerified()).param("waste", r.wasteDisposed())
					.param("instructions", r.instructionsGiven()).param("note", r.noteEnc())
					.param("at", Timestamp.from(r.signedAt())).update();
		}
		catch (DuplicateKeyException ex) {
			throw new Conflict("This procedure was already recorded as performed in this consultation.");
		}
	}

	@Override
	public Optional<ProcedureRecord> findRecord(UUID id) {
		return jdbc.sql("SELECT " + RECORD_COLUMNS + " FROM nursing.procedure_records WHERE id = :id").param("id", id)
				.query((rs, n) -> record(rs)).optional();
	}

	@Override
	public List<ProcedureRecord> records(UUID encounterId) {
		return jdbc.sql("SELECT " + RECORD_COLUMNS + " FROM nursing.procedure_records WHERE encounter_id = :e ORDER BY seq")
				.param("e", encounterId).query((rs, n) -> record(rs)).list();
	}

	private static ProcedureRecord record(ResultSet rs) throws SQLException {
		return new ProcedureRecord(rs.getObject("id", UUID.class), rs.getObject("encounter_id", UUID.class),
				rs.getObject("definition_id", UUID.class), rs.getString("definition_code"), rs.getInt("definition_version"),
				rs.getObject("professional_id", UUID.class), rs.getString("author_name"),
				ProcedureOutcome.valueOf(rs.getString("outcome")), rs.getBoolean("suitability_checked"),
				rs.getBoolean("equipment_checked"), (Boolean) rs.getObject("prescription_verified"),
				(Boolean) rs.getObject("patient_items_verified"), rs.getBoolean("waste_disposed"),
				rs.getBoolean("instructions_given"), rs.getString("note_enc"), rs.getTimestamp("signed_at").toInstant());
	}
}
