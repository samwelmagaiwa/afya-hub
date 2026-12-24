package tz.healthcare.modules.followup.presentation.rest;

import java.time.Instant;
import java.util.List;
import java.util.UUID;

import org.springframework.http.HttpStatus;
import org.springframework.security.access.prepost.PreAuthorize;
import org.springframework.web.bind.annotation.GetMapping;
import org.springframework.web.bind.annotation.PathVariable;
import org.springframework.web.bind.annotation.PostMapping;
import org.springframework.web.bind.annotation.RequestBody;
import org.springframework.web.bind.annotation.RequestHeader;
import org.springframework.web.bind.annotation.RequestMapping;
import org.springframework.web.bind.annotation.RequestParam;
import org.springframework.web.bind.annotation.ResponseStatus;
import org.springframework.web.bind.annotation.RestController;

import jakarta.validation.Valid;
import jakarta.validation.constraints.Max;
import jakarta.validation.constraints.Min;
import jakarta.validation.constraints.NotBlank;
import jakarta.validation.constraints.NotNull;
import jakarta.validation.constraints.Pattern;
import jakarta.validation.constraints.Size;
import tz.healthcare.modules.followup.application.dto.FollowUpDtos.Answer;
import tz.healthcare.modules.followup.application.dto.FollowUpDtos.EpisodeView;
import tz.healthcare.modules.followup.application.dto.FollowUpDtos.FollowUpList;
import tz.healthcare.modules.followup.application.dto.FollowUpDtos.FollowUpView;
import tz.healthcare.modules.followup.application.dto.FollowUpDtos.QuestionInput;
import tz.healthcare.modules.followup.application.dto.FollowUpDtos.ScheduleCommand;
import tz.healthcare.modules.followup.application.service.FollowUpService;

/**
 * Care episodes and follow-ups. The caller comes from the token and the care relationship from the database; no patient,
 * professional, facility, status, red-flag value or time of response is accepted in any body or parameter.
 */
@RestController
@RequestMapping("/api/v1")
@PreAuthorize("isAuthenticated()")
class FollowUpController {

	record OpenRequest(@NotBlank @Size(min = 3, max = 100) String title) {
	}

	record QuestionRequest(@NotBlank @Size(min = 3, max = 200) String text, @NotNull @Pattern(regexp = "^[A-Z_0-9]{1,16}$") String type,
			@Pattern(regexp = "^(YES|NO)$") String redFlagOn, @Min(0) @Max(10) Integer redFlagAtLeast) {
		QuestionInput toInput() {
			return new QuestionInput(text, type, redFlagOn, redFlagAtLeast);
		}
	}

	record ScheduleRequest(@NotNull Instant dueAt, @NotNull @Size(min = 1, max = 10) List<@NotNull @Valid QuestionRequest> questions) {
	}

	record AnswerRequest(@NotBlank @Size(max = 8) String questionId, @NotNull @Size(max = 300) String value) {
		Answer toAnswer() {
			return new Answer(questionId, value);
		}
	}

	record RespondRequest(@NotNull @Size(min = 1, max = 10) List<@NotNull @Valid AnswerRequest> answers) {
	}

	record ReviewRequest(@NotNull @Pattern(regexp = "^[A-Z_]{1,24}$") String action, @Size(max = 500) String note) {
	}

	private final FollowUpService followUps;

	FollowUpController(FollowUpService followUps) {
		this.followUps = followUps;
	}

	@PostMapping("/encounters/{encounterId}/care-episode")
	@ResponseStatus(HttpStatus.CREATED)
	EpisodeView open(@PathVariable UUID encounterId, @Valid @RequestBody OpenRequest r) {
		return followUps.openEpisode(encounterId, r.title());
	}

	@GetMapping("/encounters/{encounterId}/care-episode")
	EpisodeView ofEncounter(@PathVariable UUID encounterId) {
		return followUps.episodeOfEncounter(encounterId);
	}

	@GetMapping("/care-episodes/{id}")
	EpisodeView episode(@PathVariable UUID id) {
		return followUps.episode(id);
	}

	@PostMapping("/care-episodes/{id}/closure")
	EpisodeView close(@PathVariable UUID id) {
		return followUps.close(id);
	}

	@PostMapping("/care-episodes/{id}/follow-ups")
	@ResponseStatus(HttpStatus.CREATED)
	FollowUpView schedule(@PathVariable UUID id, @Valid @RequestBody ScheduleRequest r,
			@RequestHeader(name = "Idempotency-Key", required = false) @Size(max = 64) String idempotencyKey) {
		return followUps.schedule(id, new ScheduleCommand(r.dueAt(), r.questions().stream().map(QuestionRequest::toInput).toList()),
				idempotencyKey);
	}

	@GetMapping("/follow-ups/{id}")
	FollowUpView get(@PathVariable UUID id) {
		return followUps.get(id);
	}

	@PostMapping("/follow-ups/{id}/cancellation")
	FollowUpView cancel(@PathVariable UUID id) {
		return followUps.cancel(id);
	}

	@PostMapping("/follow-ups/{id}/responses")
	@ResponseStatus(HttpStatus.CREATED)
	FollowUpView respond(@PathVariable UUID id, @Valid @RequestBody RespondRequest r) {
		return followUps.respond(id, r.answers().stream().map(AnswerRequest::toAnswer).toList());
	}

	@PostMapping("/follow-ups/{id}/review")
	FollowUpView review(@PathVariable UUID id, @Valid @RequestBody ReviewRequest r) {
		return followUps.review(id, r.action(), r.note());
	}

	@GetMapping("/patients/me/follow-ups")
	FollowUpList mine(@RequestParam(required = false) @Pattern(regexp = "^[A-Z_]{1,16}$") String status,
			@RequestParam(required = false) @Min(1) @Max(100) Integer size) {
		return followUps.mine(status, size);
	}

	@GetMapping("/professionals/me/follow-ups")
	FollowUpList assigned(@RequestParam(required = false) @Pattern(regexp = "^[A-Z_]{1,16}$") String status,
			@RequestParam(required = false) @Min(1) @Max(100) Integer size) {
		return followUps.assigned(status, size);
	}
}
