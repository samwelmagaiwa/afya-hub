package tz.healthcare.modules.nursing.domain.model;

import java.time.Instant;
import java.util.List;
import java.util.UUID;

import tz.healthcare.modules.nursing.domain.enums.DefinitionStatus;

/**
 * A controlled definition of a nursing procedure (clinical specification section 7). Immutable once published: a change
 * is a new version. The author and approver are user ids and are never shown to the public.
 */
public record ProcedureDefinition(UUID id, String code, int version, DefinitionStatus status, String name,
		String summary, List<String> authorizedProfessions, List<String> locationModes, int expectedMinutes,
		boolean requiresPrescription, boolean requiresReferral, String prerequisites, String exclusionCriteria,
		String escalationInstructions, String infectionPrevention, String wasteDisposal,
		String postProcedureInstructions, String documentationTemplate, List<ProcedureItem> items, UUID authorUserId,
		UUID approvedByUserId, Instant createdAt, Instant updatedAt, Instant publishedAt) {
}
