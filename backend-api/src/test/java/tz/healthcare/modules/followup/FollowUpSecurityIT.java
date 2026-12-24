package tz.healthcare.modules.followup;

import static org.assertj.core.api.Assertions.assertThat;
import static org.springframework.test.web.servlet.request.MockMvcRequestBuilders.delete;
import static org.springframework.test.web.servlet.request.MockMvcRequestBuilders.get;
import static org.springframework.test.web.servlet.request.MockMvcRequestBuilders.post;
import static org.springframework.test.web.servlet.result.MockMvcResultMatchers.header;
import static org.springframework.test.web.servlet.result.MockMvcResultMatchers.jsonPath;
import static org.springframework.test.web.servlet.result.MockMvcResultMatchers.status;

import java.time.Instant;
import java.util.UUID;

import org.junit.jupiter.api.Test;
import org.springframework.test.context.TestPropertySource;

/** Who may write, answer and read follow-ups, and what the audit and the database hold (threat model X1 to X15). */
// The limiter is off so many requests from one test user reach the rules under test.
@TestPropertySource(properties = "afya.rate-limit.enabled=false")
class FollowUpSecurityIT extends FollowUpTestBase {

	private String pharmacist() throws Exception {
		String sub = newSubject();
		verify(submittedProfessional(sub, "PHARMACIST"));
		return sub;
	}

	@Test
	void onlyTheResponsibleProfessionalWrites() throws Exception {
		Consult v = consult();
		String episode = opened(v);
		String id = scheduled(v, episode);
		Consult other = consult(); // another doctor with their own consultation
		String staff = memberOf(v.clinic().facility(), "STAFF");
		// Without the right: 403. With the right but no relationship: 404.
		for (String who : new String[] { v.patient(), pharmacist(), officer(), reviewer(), staff, v.clinic().owner(), newSubject() }) {
			open(who, v.encounter(), "Take over").andExpect(status().isForbidden());
			schedule(who, episode, scheduleBody(Instant.now().plusSeconds(86_400), standardQuestions()), key()).andExpect(status().isForbidden());
			mvc.perform(as(post("/api/v1/follow-ups/" + id + "/cancellation"), who)).andExpect(status().isForbidden());
			review(who, id, "{\"action\":\"NO_FURTHER_ACTION\"}").andExpect(status().isForbidden());
		}
		for (String who : new String[] { other.doctor(), clinic().nurse() }) {
			open(who, v.encounter(), "Take over").andExpect(status().isNotFound());
			schedule(who, episode, scheduleBody(Instant.now().plusSeconds(86_400), standardQuestions()), key()).andExpect(status().isNotFound());
			mvc.perform(as(post("/api/v1/follow-ups/" + id + "/cancellation"), who)).andExpect(status().isNotFound());
			mvc.perform(as(post("/api/v1/care-episodes/" + episode + "/closure"), who)).andExpect(status().isNotFound());
			mvc.perform(as(get("/api/v1/care-episodes/" + episode), who)).andExpect(status().isNotFound());
			followUp(who, id).andExpect(status().isNotFound());
		}
		assertThat(count("select count(*) from followup.follow_ups where episode_id = ?::uuid", episode)).isEqualTo(1L);
		assertThat(count("select count(*) from followup.follow_up_cancellations where follow_up_id = ?::uuid", id)).isZero();
	}

	@Test
	void onlyTheBookerAnswers() throws Exception {
		Consult v = consult();
		String due = planted(opened(v), -5);
		Consult other = consult();
		for (String who : new String[] { patient(), other.patient() }) {
			respond(who, due, answers("NO", "1", "")).andExpect(status().isNotFound());
			followUp(who, due).andExpect(status().isNotFound());
		}
		for (String who : new String[] { v.doctor(), other.doctor(), newSubject(), officer(), reviewer(), pharmacist() }) {
			respond(who, due, answers("NO", "1", "")).andExpect(status().isForbidden());
		}
		assertThat(count("select count(*) from followup.follow_up_responses where follow_up_id = ?::uuid", due)).isZero();
		respond(v.patient(), UUID.randomUUID().toString(), answers("NO", "1", "")).andExpect(status().isNotFound());
		respond(v.patient(), due, answers("NO", "1", "")).andExpect(status().isCreated());
	}

	@Test
	void aSuspendedDoctorLosesAccess() throws Exception {
		Consult v = consult();
		String episode = opened(v);
		String due = planted(episode, -5);
		respond(v.patient(), due, answers("YES", "9", "")).andExpect(status().isCreated());
		mvc.perform(json(as(post("/api/v1/admin/professional-verifications/" + v.clinic().professional() + "/suspension"), officer()),
				"{\"reason\":\"Complaint under investigation\"}")).andExpect(status().isOk());
		schedule(v.doctor(), episode, scheduleBody(Instant.now().plusSeconds(86_400), standardQuestions()), key()).andExpect(status().isForbidden());
		review(v.doctor(), due, "{\"action\":\"NO_FURTHER_ACTION\"}").andExpect(status().isForbidden());
		mvc.perform(as(post("/api/v1/care-episodes/" + episode + "/closure"), v.doctor())).andExpect(status().isForbidden());
		assignedList(v.doctor(), "").andExpect(status().isForbidden());
		assertThat(count("select count(*) from followup.follow_up_reviews where follow_up_id = ?::uuid", due)).isZero();
		followUp(v.patient(), due).andExpect(status().isOk()); // the patient keeps their own
	}

	@Test
	void readsFollowTheRelationship_andAreAudited_withoutContent() throws Exception {
		Consult v = consult();
		String episode = opened(v);
		String due = planted(episode, -5);
		respond(v.patient(), due, answers("YES", "9", "SECRETSYMPTOM")).andExpect(status().isCreated());
		long before = auditRows("FOLLOW_UP_READ", due);
		followUp(v.doctor(), due).andExpect(status().isOk());
		followUp(v.patient(), due).andExpect(status().isOk()).andExpect(header().string("X-Content-Type-Options", "nosniff"))
				.andExpect(header().string("Cache-Control", org.hamcrest.Matchers.containsString("no-store")));
		assertThat(auditRows("FOLLOW_UP_READ", due)).isEqualTo(before + 2);
		mvc.perform(as(get("/api/v1/care-episodes/" + episode), v.doctor())).andExpect(status().isOk());
		assertThat(auditRows("CARE_EPISODE_READ", episode)).isEqualTo(1L);
		assertThat(auditRows("FOLLOW_UP_RESPONDED", due)).isEqualTo(1L);
		// What was read, written or answered is not in the audit.
		for (String needle : new String[] { "SECRETSYMPTOM", "Fever follow-up", "fever today" }) {
			assertThat(count("select count(*) from audit.audit_events where details like ?", "%" + needle + "%")).isZero();
		}
		// The patient never reaches the clinician's reading routes.
		mvc.perform(as(get("/api/v1/care-episodes/" + episode), v.patient())).andExpect(status().isForbidden());
		assignedList(v.patient(), "").andExpect(status().isForbidden());
	}

	@Test
	void whatIsStoredIsEncrypted() throws Exception {
		Consult v = consult();
		String episode = opened(v);
		String due = planted(episode, -5);
		respond(v.patient(), due, answers("YES", "9", "SECRETSYMPTOM")).andExpect(status().isCreated());
		review(v.doctor(), due, "{\"action\":\"BOOK_VISIT\",\"note\":\"SECRETNOTE\"}").andExpect(status().isOk());
		for (String sql : new String[] { "select title_enc from followup.care_episodes", "select questions_enc from followup.follow_ups",
				"select answers_enc from followup.follow_up_responses", "select note_enc from followup.follow_up_reviews" }) {
			String stored = jdbc.queryForObject(sql + " limit 1", String.class);
			assertThat(stored).isNotBlank().doesNotContain("Fever").doesNotContain("SECRET").doesNotContain("fever today");
		}
	}

	@Test
	void theThingsAreAppendOnly() throws Exception {
		Consult v = consult();
		String episode = opened(v);
		String due = planted(episode, -5);
		respond(v.patient(), due, answers("YES", "9", "")).andExpect(status().isCreated());
		for (String sql : new String[] { "update followup.follow_up_responses set red_flag = false",
				"delete from followup.follow_up_responses", "update followup.follow_ups set due_at = now()",
				"delete from followup.follow_ups", "update followup.care_episodes set professional_id = gen_random_uuid()",
				"delete from followup.care_episodes" }) {
			org.junit.jupiter.api.Assertions.assertThrows(org.springframework.dao.DataAccessException.class, () -> jdbc.update(sql), sql);
		}
		assertThat(count("select count(*) from followup.follow_up_responses where red_flag and follow_up_id = ?::uuid", due)).isEqualTo(1L);
	}

	@Test
	void racingAnswersAndReviewsLeaveOne() throws Exception {
		Consult v = consult();
		String due = planted(opened(v), -5);
		var pool = java.util.concurrent.Executors.newFixedThreadPool(6);
		try {
			var tasks = new java.util.ArrayList<java.util.concurrent.Callable<Integer>>();
			for (int i = 0; i < 6; i++) {
				tasks.add(() -> respond(v.patient(), due, answers("NO", "1", "")).andReturn().getResponse().getStatus());
			}
			var results = pool.invokeAll(tasks);
			int created = 0;
			for (var f : results) {
				if (f.get() == 201) {
					created++;
				}
			}
			assertThat(created).isEqualTo(1);
		}
		finally {
			pool.shutdownNow();
		}
		assertThat(count("select count(*) from followup.follow_up_responses where follow_up_id = ?::uuid", due)).isEqualTo(1L);
	}

	@Test
	void aGuardianSeesADependantsFollowUpsOnlyWhileTheirAuthorityHolds() throws Exception {
		Clinic c = doctorClinic();
		String guardian = patient();
		String child = dependantOf(guardian);
		String slot = read(mvc.perform(json(as(post("/api/v1/professionals/me/availability"), c.nurse()),
				publishBody(c.facility(), "CONSULTATION", "FACILITY", in(900), in(930), 30))).andExpect(status().isCreated()), "$[0].id");
		String appointment = read(mvc.perform(json(as(post("/api/v1/appointments"), guardian),
				"{\"slotId\":\"" + slot + "\",\"dependantId\":\"" + child + "\"}").header("Idempotency-Key", key()))
				.andExpect(status().isCreated()), "$.id");
		mvc.perform(json(as(post("/api/v1/appointments/" + appointment + "/decision"), c.nurse()), "{\"decision\":\"ACCEPT\"}"))
				.andExpect(status().isOk());
		startsIn(appointment, 5);
		String encounter = read(start(c.nurse(), appointment).andExpect(status().isCreated()), "$.id");
		String episode = read(open(c.nurse(), encounter, "Child follow-up").andExpect(status().isCreated()), "$.id");
		String due = planted(episode, -5);
		mineList(guardian, "").andExpect(jsonPath("$.items.length()").value(1));
		respond(guardian, due, answers("NO", "1", "")).andExpect(status().isCreated());
		mvc.perform(as(delete("/api/v1/patients/me/dependants/" + child), guardian)).andExpect(status().isOk());
		mineList(guardian, "").andExpect(jsonPath("$.items.length()").value(0));
		followUp(guardian, due).andExpect(status().isNotFound());
	}

	@Test
	void theListsAreIsolated() throws Exception {
		Consult v = consult();
		String episode = opened(v);
		scheduled(v, episode);
		mineList(v.patient(), "").andExpect(status().isOk()).andExpect(jsonPath("$.items.length()").value(1))
				.andExpect(jsonPath("$.items[0].questions").doesNotExist()).andExpect(jsonPath("$.items[0].response").doesNotExist());
		mineList(patient(), "").andExpect(jsonPath("$.items.length()").value(0));
		mineList(newSubject(), "").andExpect(status().isForbidden());
		mineList(v.doctor(), "").andExpect(status().isForbidden());
		assignedList(v.doctor(), "").andExpect(jsonPath("$.items.length()").value(1));
		assignedList(consult().doctor(), "").andExpect(jsonPath("$.items.length()").value(0));
	}

	@Test
	void everyRouteRefusesAnonymousCallers() throws Exception {
		String id = UUID.randomUUID().toString();
		for (String path : new String[] { "/encounters/" + id + "/care-episode", "/care-episodes/" + id + "/closure",
				"/care-episodes/" + id + "/follow-ups", "/follow-ups/" + id + "/cancellation", "/follow-ups/" + id + "/responses",
				"/follow-ups/" + id + "/review" }) {
			mvc.perform(post("/api/v1" + path).contentType("application/json").content("{}")).andExpect(status().isUnauthorized());
		}
		for (String path : new String[] { "/encounters/" + id + "/care-episode", "/care-episodes/" + id, "/follow-ups/" + id,
				"/patients/me/follow-ups", "/professionals/me/follow-ups" }) {
			mvc.perform(get("/api/v1" + path)).andExpect(status().isUnauthorized());
		}
	}
}
