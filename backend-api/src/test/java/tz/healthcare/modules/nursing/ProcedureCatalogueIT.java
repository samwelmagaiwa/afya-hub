package tz.healthcare.modules.nursing;

import static org.assertj.core.api.Assertions.assertThat;
import static org.assertj.core.api.Assertions.assertThatThrownBy;
import static org.springframework.test.web.servlet.request.MockMvcRequestBuilders.get;
import static org.springframework.test.web.servlet.request.MockMvcRequestBuilders.post;
import static org.springframework.test.web.servlet.result.MockMvcResultMatchers.jsonPath;
import static org.springframework.test.web.servlet.result.MockMvcResultMatchers.status;

import java.util.ArrayList;
import java.util.List;
import java.util.UUID;
import java.util.concurrent.CountDownLatch;
import java.util.concurrent.ExecutorService;
import java.util.concurrent.Executors;
import java.util.concurrent.Future;

import org.junit.jupiter.api.Test;
import org.springframework.test.context.TestPropertySource;

import tz.healthcare.shared.security.Role;

/** The controlled catalogue: who writes, who publishes, what is immutable, what the public sees (threat model P1 to P6). */
// The limiter is off so many requests from one test user reach the rules under test.
@TestPropertySource(properties = "afya.rate-limit.enabled=false")
class ProcedureCatalogueIT extends NursingTestBase {

	@Test
	void onlyClinicalReviewersAuthorOrApprove() throws Exception {
		String code = code();
		String id = read(draft(reviewer(), code, standard()).andExpect(status().isCreated()), "$.id");
		String admin = newSubject();
		grant(admin, Role.PLATFORM_ADMIN);
		String compliance = newSubject();
		grant(compliance, Role.COMPLIANCE_OFFICER);
		for (String who : new String[] { patient(), officer(), admin, compliance, clinic().nurse(), newSubject() }) {
			draft(who, code(), standard()).andExpect(status().isForbidden());
			edit(who, id, standard()).andExpect(status().isForbidden());
			approve(who, id).andExpect(status().isForbidden());
			retire(who, id).andExpect(status().isForbidden());
			mvc.perform(as(get(ADMIN), who)).andExpect(status().isForbidden());
			mvc.perform(as(get(ADMIN + "/" + id), who)).andExpect(status().isForbidden());
		}
		mvc.perform(post(ADMIN).contentType("application/json").content("{}")).andExpect(status().isUnauthorized());
		mvc.perform(get(ADMIN)).andExpect(status().isUnauthorized());
	}

	@Test
	void theAuthorCannotApproveTheirOwnDraft() throws Exception {
		String author = reviewer();
		String other = reviewer();
		String id = read(draft(author, code(), standard()).andExpect(status().isCreated()), "$.id");
		approve(author, id).andExpect(status().isForbidden());
		edit(other, id, standard()).andExpect(status().isForbidden()); // only the author changes a draft
		mvc.perform(as(get(ADMIN + "/" + id), author)).andExpect(jsonPath("$.authoredByMe").value(true));
		mvc.perform(as(get(ADMIN + "/" + id), other)).andExpect(jsonPath("$.authoredByMe").value(false));
		approve(other, id).andExpect(status().isOk()).andExpect(jsonPath("$.status").value("PUBLISHED"));
		approve(other, id).andExpect(status().isUnprocessableContent()); // already published
	}

	@Test
	void aPublishedDefinitionCannotBeChanged() throws Exception {
		String code = code();
		String author = reviewer();
		String id = read(draft(author, code, standard()).andExpect(status().isCreated()), "$.id");
		approve(reviewer(), id).andExpect(status().isOk());
		edit(author, id, standard()).andExpect(status().isUnprocessableContent());
		// The database refuses it too, even for the owner connection that sets the tests up.
		assertThatThrownBy(() -> jdbc.update("update nursing.procedure_definitions set name = 'Changed' where id = ?::uuid", id))
				.rootCause().hasMessageContaining("cannot be changed");
		assertThatThrownBy(() -> jdbc.update("update nursing.procedure_items set name = 'Changed' where definition_id = ?::uuid", id))
				.rootCause().hasMessageContaining("cannot be changed");
		assertThatThrownBy(() -> jdbc.update("insert into nursing.procedure_items (definition_id, position, name, kind, responsible) "
				+ "values (?::uuid, 9, 'Extra', 'CONSUMABLE', 'PROVIDER')", id)).rootCause().hasMessageContaining("cannot be changed");
		assertThatThrownBy(() -> jdbc.update("delete from nursing.procedure_definitions where id = ?::uuid", id))
				.rootCause().hasMessageContaining("cannot be deleted");
		assertThatThrownBy(() -> jdbc.update("update nursing.procedure_definitions set status = 'DRAFT' where id = ?::uuid", id))
				.rootCause().hasMessageContaining("only moves from published to retired");
		// The two-person rule is also a table constraint: a published row needs an approver who is not the author.
		assertThatThrownBy(() -> jdbc.update("insert into nursing.procedure_definitions (id, code, version, status, name, summary, "
				+ "authorized_professions, location_modes, expected_minutes, requires_prescription, requires_referral, "
				+ "escalation_instructions, infection_prevention, waste_disposal, post_procedure_instructions, author_user_id, "
				+ "approved_by_user_id, created_at, updated_at, published_at) values (gen_random_uuid(), ?, 1, 'PUBLISHED', 'n', 's', "
				+ "'{NURSE}', '{FACILITY}', 10, false, false, 'e', 'i', 'w', 'p', ?::uuid, ?::uuid, now(), now(), now())",
				code(), id, id)).rootCause().hasMessageContaining("procedure_two_person_ck");
	}

	@Test
	void aDefinitionMustBeCompleteAndPlain() throws Exception {
		String author = reviewer();
		String c = code();
		// Hostile or malformed content never reaches the table.
		draft(author, c, standard().replace("Clean and dress a minor wound.", "<script>alert(1)</script>")).andExpect(status().isUnprocessableContent());
		draft(author, c, standard().replace("Wash hands", "Wash\\u0007hands")).andExpect(status().isUnprocessableContent());
		draft(author, c, standard().replace("\"name\":\"Wound dressing\"", "\"name\":\"Wound\",\"role\":\"ADMIN\"")).andExpect(status().isBadRequest());
		draft(author, c, standard().replace("\"expectedMinutes\":30", "\"expectedMinutes\":3")).andExpect(status().isBadRequest());
		draft(author, c, standard().replace("\"NURSE\",\"MIDWIFE\"", "\"DOCTOR\"")).andExpect(status().isUnprocessableContent());
		draft(author, c, standard().replace("\"FACILITY\",\"HOME_VISIT\"", "\"TELE_CONSULT\"")).andExpect(status().isUnprocessableContent());
		draft(author, c, standard().replace("CONSUMABLE", "WEAPON")).andExpect(status().isUnprocessableContent());
		draft(author, c, standard().replace("Keep the dressing dry", "x".repeat(2001))).andExpect(status().isBadRequest());
		draft(author, "bad", standard()).andExpect(status().isBadRequest());
		draft(author, "x'; DROP TABLE nursing.procedure_definitions; --", standard()).andExpect(status().isBadRequest());
		// A medicine the patient supplies is allowed only when the procedure requires a prescription.
		draft(author, c, content("[\"NURSE\"]", "[\"FACILITY\"]", false, PATIENT_ITEMS)).andExpect(status().isUnprocessableContent());
		draft(author, c, content("[\"NURSE\"]", "[\"FACILITY\"]", true, PATIENT_ITEMS)).andExpect(status().isCreated());
		// A draft can be saved half-written, but not published until every safety section is there.
		String half = read(draft(author, code(), standard().replace("Wash hands, wear gloves, use a sterile field.", ""))
				.andExpect(status().isCreated()), "$.id");
		String approver = reviewer();
		approve(approver, half).andExpect(status().isUnprocessableContent());
		edit(author, half, standard()).andExpect(status().isOk());
		approve(approver, half).andExpect(status().isOk());
		// Only one draft per code at a time.
		String again = code();
		draft(author, again, standard()).andExpect(status().isCreated());
		draft(reviewer(), again, standard()).andExpect(status().isConflict());
		assertThat(jdbc.queryForObject("select count(*) from nursing.procedure_definitions where code = ?", Long.class, again)).isEqualTo(1L);
	}

	@Test
	void racingApprovalsLeaveOnePublishedVersion() throws Exception {
		String code = code();
		String id = read(draft(reviewer(), code, standard()).andExpect(status().isCreated()), "$.id");
		List<String> approvers = new ArrayList<>();
		for (int i = 0; i < 4; i++) {
			approvers.add(reviewer());
		}
		ExecutorService pool = Executors.newFixedThreadPool(approvers.size());
		CountDownLatch go = new CountDownLatch(1);
		List<Future<Integer>> results = new ArrayList<>();
		for (String sub : approvers) {
			results.add(pool.submit(() -> {
				go.await();
				return approve(sub, id).andReturn().getResponse().getStatus();
			}));
		}
		go.countDown();
		int ok = 0;
		for (Future<Integer> f : results) {
			if (f.get() == 200) {
				ok++;
			}
		}
		pool.shutdown();
		assertThat(ok).isEqualTo(1);
		assertThat(jdbc.queryForObject("select count(*) from nursing.procedure_definitions where code = ? and status = 'PUBLISHED'",
				Long.class, code)).isEqualTo(1L);
		assertThat(auditRows("PROCEDURE_PUBLISHED", id)).isEqualTo(1L);
	}

	@Test
	void thePublicSeesPublishedContentOnly() throws Exception {
		String code = code();
		String author = reviewer();
		String id = read(draft(author, code, standard()).andExpect(status().isCreated()), "$.id");
		String patient = patient();
		published(patient, code).andExpect(status().isNotFound());
		assertThat(body(mvc.perform(as(get("/api/v1/nursing/procedures"), patient)).andExpect(status().isOk()))).doesNotContain(code);
		approve(reviewer(), id).andExpect(status().isOk());
		String shown = body(published(patient, code).andExpect(status().isOk()).andExpect(jsonPath("$.version").value(1)));
		assertThat(shown).contains("Wound dressing", "Dressing pack").doesNotContain("authorUserId", "approvedBy", "status", "\"id\"");
		assertThat(body(mvc.perform(as(get("/api/v1/nursing/procedures"), patient)).andExpect(status().isOk()))).contains(code);
		published(newSubject(), code).andExpect(status().isOk());
		mvc.perform(get("/api/v1/nursing/procedures/" + code)).andExpect(status().isUnauthorized());
		mvc.perform(as(get("/api/v1/nursing/procedures/not-a-code"), patient)).andExpect(status().isBadRequest());
		retire(reviewer(), id).andExpect(status().isOk()).andExpect(jsonPath("$.status").value("RETIRED"));
		published(patient, code).andExpect(status().isNotFound());
		assertThat(body(mvc.perform(as(get("/api/v1/nursing/procedures"), patient)).andExpect(status().isOk()))).doesNotContain(code);
		retire(reviewer(), id).andExpect(status().isUnprocessableContent());
		assertThat(UUID.fromString(id)).isNotNull();
	}
}
