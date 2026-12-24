package tz.healthcare.modules.followup.application.dto;

import java.time.Instant;
import java.util.List;
import java.util.UUID;

/** What the API takes and returns: allow-lists, never a stored row. No internal id, name or contact detail. */
public final class FollowUpDtos {

	private FollowUpDtos() {
	}

	/**
	 * A question as the clinician defines it. {@code redFlagOn} is {@code YES} or {@code NO} for a YES_NO question and
	 * {@code redFlagAtLeast} a value from 0 to 10 for a SCALE_0_10 question; a SHORT_TEXT question never flags.
	 */
	public record QuestionDef(String id, String text, String type, String redFlagOn, Integer redFlagAtLeast) {
	}

	public record QuestionInput(String text, String type, String redFlagOn, Integer redFlagAtLeast) {
	}

	/** What the patient sees of a question: never the clinician's thresholds. */
	public record PatientQuestion(String id, String text, String type) {
	}

	public record Answer(String questionId, String value) {
	}

	public record ScheduleCommand(Instant dueAt, List<QuestionInput> questions) {
	}

	public record ReviewView(String action, String note, Instant reviewedAt) {
	}

	public record ResponseView(List<Answer> answers, Instant respondedAt) {
	}

	/**
	 * One follow-up. A patient's copy has {@code questions} without thresholds (and none before it is due), no
	 * {@code redFlag}, no review note, and {@code showEmergencyGuidance} when an answer crossed a threshold.
	 */
	public record FollowUpView(UUID id, UUID episodeId, String status, Instant dueAt, Instant answerBy, String channel,
			String subjectPublicId, String episodeTitle, List<?> questions, ResponseView response, Boolean redFlag,
			Boolean showEmergencyGuidance, ReviewView review) {
	}

	public record FollowUpList(List<FollowUpView> items) {
	}

	public record EpisodeView(UUID id, UUID encounterId, String status, String title, String subjectPublicId, Instant openedAt,
			Instant closedAt, List<FollowUpView> followUps) {
	}
}
