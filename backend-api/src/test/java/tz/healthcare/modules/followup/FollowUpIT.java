package tz.healthcare.modules.followup;

import static org.assertj.core.api.Assertions.assertThat;
import static org.springframework.test.web.servlet.request.MockMvcRequestBuilders.post;
import static org.springframework.test.web.servlet.result.MockMvcResultMatchers.jsonPath;
import static org.springframework.test.web.servlet.result.MockMvcResultMatchers.status;

import java.time.Instant;
import java.util.UUID;

import org.junit.jupiter.api.Test;
import org.springframework.test.context.TestPropertySource;

/** The follow-up life: open, schedule, answer, review, close, and the rules on time, answers and flags. */
// The limiter is off so many requests from one test user reach the rules under test.
@TestPropertySource(properties = "afya.rate-limit.enabled=false")
class FollowUpIT extends FollowUpTestBase {

	@Test
	void theHappyPath_andAFlaggedAnswerNeedsReview() throws Exception {
		Consult v = consult();
		String episode = opened(v);
		open(v.doctor(), v.encounter(), "Another title").andExpect(status().isConflict());
		String id = scheduled(v, episode);
		followUp(v.doctor(), id).andExpect(status().isOk()).andExpect(jsonPath("$.status").value("SCHEDULED"))
				.andExpect(jsonPath("$.questions.length()").value(3)).andExpect(jsonPath("$.questions[0].redFlagOn").value("YES"));
		// Not yet due: the patient sees the follow-up exists but not the questions, and cannot answer.
		followUp(v.patient(), id).andExpect(status().isOk()).andExpect(jsonPath("$.questions").doesNotExist());
		respond(v.patient(), id, answers("NO", "2", "fine")).andExpect(status().isUnprocessableEntity());

		String due = planted(episode, -5);
		followUp(v.patient(), due).andExpect(jsonPath("$.status").value("DUE")).andExpect(jsonPath("$.questions.length()").value(3))
				// The patient never sees the clinician's thresholds.
				.andExpect(jsonPath("$.questions[0].redFlagOn").doesNotExist()).andExpect(jsonPath("$.questions[1].redFlagAtLeast").doesNotExist());
		respond(v.patient(), due, answers("YES", "3", "some words")).andExpect(status().isCreated())
				.andExpect(jsonPath("$.status").value("NEEDS_REVIEW")).andExpect(jsonPath("$.showEmergencyGuidance").value(true))
				.andExpect(jsonPath("$.redFlag").doesNotExist());
		followUp(v.doctor(), due).andExpect(jsonPath("$.redFlag").value(true)).andExpect(jsonPath("$.response.answers[0].value").value("YES"));
		assignedList(v.doctor(), "?status=NEEDS_REVIEW").andExpect(jsonPath("$.items.length()").value(1));

		// Closing is refused while an answer waits for review, and while a follow-up is still scheduled.
		mvc.perform(as(post("/api/v1/care-episodes/" + episode + "/closure"), v.doctor())).andExpect(status().isUnprocessableEntity());
		review(v.doctor(), due, "{\"action\":\"PHONE_CALL_MADE\",\"note\":\"Called, improving.\"}").andExpect(status().isOk())
				.andExpect(jsonPath("$.status").value("REVIEWED")).andExpect(jsonPath("$.review.note").value("Called, improving."));
		review(v.doctor(), due, "{\"action\":\"NO_FURTHER_ACTION\"}").andExpect(status().isUnprocessableEntity());
		// The patient learns the step, never the note.
		followUp(v.patient(), due).andExpect(jsonPath("$.review.action").value("PHONE_CALL_MADE")).andExpect(jsonPath("$.review.note").doesNotExist());
		mvc.perform(as(post("/api/v1/follow-ups/" + id + "/cancellation"), v.doctor())).andExpect(status().isOk())
				.andExpect(jsonPath("$.status").value("CANCELLED"));
		mvc.perform(as(post("/api/v1/care-episodes/" + episode + "/closure"), v.doctor())).andExpect(status().isOk())
				.andExpect(jsonPath("$.status").value("CLOSED"));
		schedule(v.doctor(), episode, scheduleBody(Instant.now().plusSeconds(86_400), standardQuestions()), key())
				.andExpect(status().isUnprocessableEntity());
	}

	@Test
	void anUnflaggedAnswerIsJustRecorded() throws Exception {
		Consult v = consult();
		String due = planted(opened(v), -5);
		respond(v.patient(), due, answers("NO", "6", "")).andExpect(status().isCreated()).andExpect(jsonPath("$.status").value("RESPONDED"))
				.andExpect(jsonPath("$.showEmergencyGuidance").value(false));
		// The scale threshold is at or above 7.
		Consult other = consult();
		String second = planted(read(open(other.doctor(), other.encounter(), "Second").andExpect(status().isCreated()), "$.id"), -5);
		respond(other.patient(), second, answers("NO", "7", "")).andExpect(status().isCreated()).andExpect(jsonPath("$.status").value("NEEDS_REVIEW"));
	}

	@Test
	void timeRules_beforeDue_afterTheWindow_andOnlyOnce() throws Exception {
		Consult v = consult();
		String episode = opened(v);
		String future = planted(episode, 60);
		String missed = planted(episode, -(8 * 24 * 60));
		String due = planted(episode, -1);
		respond(v.patient(), future, answers("NO", "1", "")).andExpect(status().isUnprocessableEntity());
		respond(v.patient(), missed, answers("NO", "1", "")).andExpect(status().isUnprocessableEntity());
		followUp(v.patient(), missed).andExpect(jsonPath("$.status").value("MISSED"));
		respond(v.patient(), due, answers("NO", "1", "")).andExpect(status().isCreated());
		respond(v.patient(), due, answers("NO", "1", "")).andExpect(status().isUnprocessableEntity());
		assertThat(count("select count(*) from followup.follow_up_responses where follow_up_id = ?::uuid", due)).isEqualTo(1L);
		assertThat(count("select count(*) from followup.follow_up_responses where follow_up_id in (?::uuid, ?::uuid)", future, missed)).isZero();
	}

	@Test
	void badAnswersAreRefused_andNothingIsStored() throws Exception {
		Consult v = consult();
		String due = planted(opened(v), -5);
		String[] bad = {
				answers("MAYBE", "3", ""), answers("YES", "11", ""), answers("YES", "-1", ""), answers("YES", "abc", ""),
				answers("YES", "3.5", ""), answers("YES", "3", "<script>alert(1)</script>"), answers("YES", "3", "x".repeat(301)),
				"{\"answers\":[{\"questionId\":\"q1\",\"value\":\"YES\"}]}",
				"{\"answers\":[{\"questionId\":\"q1\",\"value\":\"YES\"},{\"questionId\":\"q1\",\"value\":\"NO\"},{\"questionId\":\"q3\",\"value\":\"\"}]}",
				"{\"answers\":[{\"questionId\":\"q1\",\"value\":\"YES\"},{\"questionId\":\"q2\",\"value\":\"1\"},{\"questionId\":\"q9\",\"value\":\"\"}]}",
				"{\"answers\":[]}", "{}" };
		for (String body : bad) {
			respond(v.patient(), due, body).andExpect(status().is4xxClientError());
		}
		assertThat(count("select count(*) from followup.follow_up_responses where follow_up_id = ?::uuid", due)).isZero();
		followUp(v.patient(), due).andExpect(jsonPath("$.status").value("DUE"));
	}

	@Test
	void theClientCannotSetTheFlagOrAnythingElseTheServerDecides() throws Exception {
		Consult v = consult();
		String due = planted(opened(v), -5);
		// A field the API does not define is refused, so a flag, a status or a patient id sent by the client changes nothing.
		String[] extra = {
				"{\"redFlag\":false,\"answers\":[{\"questionId\":\"q1\",\"value\":\"YES\"},{\"questionId\":\"q2\",\"value\":\"2\"},{\"questionId\":\"q3\",\"value\":\"\"}]}",
				"{\"status\":\"REVIEWED\",\"answers\":[{\"questionId\":\"q1\",\"value\":\"YES\"},{\"questionId\":\"q2\",\"value\":\"2\"},{\"questionId\":\"q3\",\"value\":\"\"}]}",
				"{\"patientId\":\"" + UUID.randomUUID() + "\",\"answers\":[{\"questionId\":\"q1\",\"value\":\"YES\"},{\"questionId\":\"q2\",\"value\":\"2\"},{\"questionId\":\"q3\",\"value\":\"\"}]}",
				"{\"answers\":[{\"questionId\":\"q1\",\"value\":\"YES\",\"redFlag\":false},{\"questionId\":\"q2\",\"value\":\"2\"},{\"questionId\":\"q3\",\"value\":\"\"}]}" };
		for (String body : extra) {
			respond(v.patient(), due, body).andExpect(status().isBadRequest());
		}
		assertThat(count("select count(*) from followup.follow_up_responses where follow_up_id = ?::uuid", due)).isZero();
		// Without them, the flag follows the answers, whatever the client believes.
		respond(v.patient(), due, answers("YES", "2", "")).andExpect(status().isCreated()).andExpect(jsonPath("$.status").value("NEEDS_REVIEW"));
		assertThat(count("select count(*) from followup.follow_up_responses where follow_up_id = ?::uuid and red_flag", due)).isEqualTo(1L);
	}

	@Test
	void questionsAreChecked() throws Exception {
		Consult v = consult();
		String episode = opened(v);
		Instant due = Instant.now().plusSeconds(86_400);
		String[] bad = {
				"[]",
				"[" + question("ok question", "YES_NO", "MAYBE", null) + "]",
				"[" + question("ok question", "YES_NO", null, 3) + "]",
				"[" + question("ok question", "SCALE_0_10", "YES", null) + "]",
				"[" + question("ok question", "SCALE_0_10", null, 11) + "]",
				"[" + question("ok question", "SHORT_TEXT", "YES", null) + "]",
				"[" + question("ok question", "SHORT_TEXT", null, 2) + "]",
				"[" + question("ok question", "VIDEO", null, null) + "]",
				"[" + question("ab", "YES_NO", null, null) + "]",
				"[" + question("<img src=x onerror=alert(1)>", "YES_NO", null, null) + "]",
				"[" + question("x".repeat(201), "YES_NO", null, null) + "]",
				"[" + String.join(",", java.util.Collections.nCopies(11, question("ok question", "YES_NO", null, null))) + "]" };
		for (String q : bad) {
			schedule(v.doctor(), episode, scheduleBody(due, q), key()).andExpect(status().is4xxClientError());
		}
		assertThat(count("select count(*) from followup.follow_ups where episode_id = ?::uuid", episode)).isZero();
	}

	@Test
	void theDueTimeIsBounded() throws Exception {
		Consult v = consult();
		String episode = opened(v);
		for (Instant due : new Instant[] { Instant.now().minusSeconds(60), Instant.now().plusSeconds(600), Instant.now().plusSeconds(181L * 86_400) }) {
			schedule(v.doctor(), episode, scheduleBody(due, standardQuestions()), key()).andExpect(status().isUnprocessableEntity());
		}
		schedule(v.doctor(), episode, "{\"dueAt\":\"tomorrow\",\"questions\":" + standardQuestions() + "}", key()).andExpect(status().isBadRequest());
		schedule(v.doctor(), episode, scheduleBody(Instant.now().plusSeconds(7200), standardQuestions()), key()).andExpect(status().isCreated());
	}

	@Test
	void anEpisodeHoldsAtMostTenFollowUps() throws Exception {
		Consult v = consult();
		String episode = opened(v);
		for (int i = 0; i < 10; i++) {
			scheduled(v, episode);
		}
		schedule(v.doctor(), episode, scheduleBody(Instant.now().plusSeconds(86_400), standardQuestions()), key())
				.andExpect(status().isUnprocessableEntity());
		assertThat(count("select count(*) from followup.follow_ups where episode_id = ?::uuid", episode)).isEqualTo(10L);
	}

	@Test
	void scheduling_isIdempotent_andNeedsAKey() throws Exception {
		Consult v = consult();
		String episode = opened(v);
		Instant due = Instant.now().plusSeconds(86_400);
		String key = key();
		String first = read(schedule(v.doctor(), episode, scheduleBody(due, standardQuestions()), key).andExpect(status().isCreated()), "$.id");
		String again = read(schedule(v.doctor(), episode, scheduleBody(due, standardQuestions()), key).andExpect(status().isCreated()), "$.id");
		assertThat(again).isEqualTo(first);
		schedule(v.doctor(), episode, scheduleBody(due.plusSeconds(60), standardQuestions()), key).andExpect(status().isUnprocessableEntity());
		mvc.perform(json(as(post("/api/v1/care-episodes/" + episode + "/follow-ups"), v.doctor()), scheduleBody(due, standardQuestions())))
				.andExpect(status().isUnprocessableEntity());
		assertThat(count("select count(*) from followup.follow_ups where episode_id = ?::uuid", episode)).isEqualTo(1L);
	}

	@Test
	void titlesAndNotesArePlainText() throws Exception {
		Consult v = consult();
		for (String title : new String[] { "", "ab", "<script>alert(1)</script>", "x".repeat(101), "'; drop table followup.care_episodes; --\u0000" }) {
			open(v.doctor(), v.encounter(), title).andExpect(status().is4xxClientError());
		}
		assertThat(count("select count(*) from followup.care_episodes where encounter_id = ?::uuid", v.encounter())).isZero();
		// SQL-looking text is only text.
		open(v.doctor(), v.encounter(), "Robert'); DROP TABLE x;--").andExpect(status().isCreated());
		assertThat(count("select count(*) from followup.care_episodes")).isGreaterThanOrEqualTo(1L);
		String episode = read(mvc.perform(as(org.springframework.test.web.servlet.request.MockMvcRequestBuilders
				.get("/api/v1/encounters/" + v.encounter() + "/care-episode"), v.doctor())).andExpect(status().isOk()), "$.id");
		String due = planted(episode, -5);
		respond(v.patient(), due, answers("YES", "3", "x'); DELETE FROM followup.follow_up_responses;--")).andExpect(status().isCreated());
		review(v.doctor(), due, "{\"action\":\"NO_FURTHER_ACTION\",\"note\":\"<b>bold</b>\"}").andExpect(status().is4xxClientError());
		review(v.doctor(), due, "{\"action\":\"EAT_MORE\"}").andExpect(status().isUnprocessableEntity());
		review(v.doctor(), due, "{\"action\":\"NO_FURTHER_ACTION\",\"note\":\"" + "n".repeat(501) + "\"}").andExpect(status().is4xxClientError());
	}

	@Test
	void statusFiltersAreAClosedSet() throws Exception {
		Consult v = consult();
		assignedList(v.doctor(), "?status=NEEDS_REVIEW").andExpect(status().isOk());
		for (String q : new String[] { "?status=x%27%20OR%201%3D1--", "?status=BOGUS", "?status=needs_review", "?size=0", "?size=101", "?size=abc" }) {
			assignedList(v.doctor(), q).andExpect(status().is4xxClientError());
			mineList(v.patient(), q).andExpect(status().is4xxClientError());
		}
	}
}
