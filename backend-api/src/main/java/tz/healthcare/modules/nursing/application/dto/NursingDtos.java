package tz.healthcare.modules.nursing.application.dto;

import java.time.Instant;
import java.util.List;
import java.util.UUID;

import tz.healthcare.modules.nursing.domain.model.ProcedureDefinition;
import tz.healthcare.modules.nursing.domain.model.ProcedureItem;

/** Commands and views for the procedure catalogue and the procedure records. Nothing here carries a user or patient id. */
public final class NursingDtos {

	private NursingDtos() {
	}

	/** What a reviewer writes. The code is given only when a draft is created; it never changes. */
	public record Content(String name, String summary, List<String> authorizedProfessions, List<String> locationModes,
			int expectedMinutes, boolean requiresPrescription, boolean requiresReferral, String prerequisites,
			String exclusionCriteria, String escalationInstructions, String infectionPrevention, String wasteDisposal,
			String postProcedureInstructions, String documentationTemplate, List<ItemView> items) {
	}

	public record ItemView(String name, String kind, String responsible, String note) {
		static ItemView of(ProcedureItem i) {
			return new ItemView(i.name(), i.kind(), i.responsible(), i.note());
		}
	}

	/** The published definition as anyone signed in sees it: no author, no approver, no status. */
	public record PublishedView(String code, int version, String name, String summary, List<String> authorizedProfessions,
			List<String> locationModes, int expectedMinutes, boolean requiresPrescription, boolean requiresReferral,
			String prerequisites, String exclusionCriteria, String escalationInstructions, String infectionPrevention,
			String wasteDisposal, String postProcedureInstructions, String documentationTemplate, List<ItemView> items,
			Instant publishedAt) {
		public static PublishedView of(ProcedureDefinition d) {
			return new PublishedView(d.code(), d.version(), d.name(), d.summary(), d.authorizedProfessions(),
					d.locationModes(), d.expectedMinutes(), d.requiresPrescription(), d.requiresReferral(),
					d.prerequisites(), d.exclusionCriteria(), d.escalationInstructions(), d.infectionPrevention(),
					d.wasteDisposal(), d.postProcedureInstructions(), d.documentationTemplate(),
					d.items().stream().map(ItemView::of).toList(), d.publishedAt());
		}
	}

	/** What a reviewer sees: every status, and whether the draft is their own (a reviewer cannot approve it). */
	public record ReviewView(UUID id, String code, int version, String status, boolean authoredByMe, String name,
			String summary, List<String> authorizedProfessions, List<String> locationModes, int expectedMinutes,
			boolean requiresPrescription, boolean requiresReferral, String prerequisites, String exclusionCriteria,
			String escalationInstructions, String infectionPrevention, String wasteDisposal,
			String postProcedureInstructions, String documentationTemplate, List<ItemView> items, Instant createdAt,
			Instant updatedAt, Instant publishedAt) {
		public static ReviewView of(ProcedureDefinition d, UUID viewer) {
			return new ReviewView(d.id(), d.code(), d.version(), d.status().name(), d.authorUserId().equals(viewer),
					d.name(), d.summary(), d.authorizedProfessions(), d.locationModes(), d.expectedMinutes(),
					d.requiresPrescription(), d.requiresReferral(), d.prerequisites(), d.exclusionCriteria(),
					d.escalationInstructions(), d.infectionPrevention(), d.wasteDisposal(), d.postProcedureInstructions(),
					d.documentationTemplate(), d.items().stream().map(ItemView::of).toList(), d.createdAt(), d.updatedAt(),
					d.publishedAt());
		}
	}

	public record RecordCommand(String procedureCode, String outcome, boolean suitabilityChecked,
			boolean equipmentChecked, Boolean prescriptionVerified, Boolean patientItemsVerified, boolean wasteDisposed,
			boolean instructionsGiven, String note) {
	}

	public record RecordView(UUID id, String procedureCode, int procedureVersion, String outcome,
			boolean suitabilityChecked, boolean equipmentChecked, Boolean prescriptionVerified,
			Boolean patientItemsVerified, boolean wasteDisposed, boolean instructionsGiven, String note,
			String authorName, Instant signedAt) {
	}

	public record RecordList(List<RecordView> items) {
	}
}
