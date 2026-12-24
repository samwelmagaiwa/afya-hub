package tz.healthcare.modules.professional;

import static org.assertj.core.api.Assertions.assertThat;
import static org.assertj.core.api.Assertions.assertThatThrownBy;
import static org.springframework.test.web.servlet.request.MockMvcRequestBuilders.get;
import static org.springframework.test.web.servlet.request.MockMvcRequestBuilders.post;
import static org.springframework.test.web.servlet.result.MockMvcResultMatchers.jsonPath;
import static org.springframework.test.web.servlet.result.MockMvcResultMatchers.status;

import java.time.LocalDate;
import java.util.UUID;

import org.junit.jupiter.api.Test;
import org.springframework.dao.DataAccessException;

import tz.healthcare.IntegrationTestBase;
import tz.healthcare.SharedTestState;
import tz.healthcare.shared.security.Role;

/**
 * See PHASE1_THREAT_MODEL.md: fail-closed verification, self-approval, duplicate claims, evidence-backed decisions,
 * encrypted registration numbers. No regulator API exists, so every application goes to manual review.
 */
class ProfessionalFlowIT extends IntegrationTestBase {

	private static String number() {
		return "TNMC/" + (SharedTestState.nextRegistrationNumber());
	}

	private String lookup(String sub, String registration) throws Exception {
		var r = mvc.perform(json(as(post("/api/v1/professional-registry/lookups"), sub), """
				{"profession":"NURSE","jurisdiction":"TZ-MAINLAND","registrationNumber":"%s"}""".formatted(registration)))
				.andExpect(status().isCreated());
		assertThat(read(r, "$.outcome")).isEqualTo("NOT_AUTHORIZED");
		assertThat(read(r, "$.nextStep")).isEqualTo("MANUAL_VERIFICATION");
		assertThat(body(r)).doesNotContain(registration);
		return read(r, "$.lookupId");
	}

	private String submit(String sub, String registration) throws Exception {
		String lookup = lookup(sub, registration);
		var r = mvc.perform(json(as(post("/api/v1/professionals/submissions"), sub),
				"""
				{"lookupId":"%s","displayName":"Neema Kimaro","qualificationSummary":"RN, 8 years"}""".formatted(lookup)))
				.andExpect(status().isCreated()).andExpect(jsonPath("$.status").value("SUBMITTED"))
				.andExpect(jsonPath("$.bookable").value(false))
				.andExpect(jsonPath("$.statusLabel").value("Verification pending"));
		assertThat(body(r)).doesNotContain(registration);
		return read(r, "$.id");
	}

	private String officer() throws Exception {
		String sub = newSubject();
		grant(sub, Role.VERIFICATION_OFFICER);
		return sub;
	}

	private static String approve() {
		return """
				{"decision":"APPROVE","sourceReference":"TNMC online register, checked by phone","licenceValidTo":"%s"}"""
				.formatted(LocalDate.now().plusYears(1));
	}

	@Test
	void anApplicationStaysPending_andNothingMakesItVerifiedExceptAnOfficer() throws Exception {
		String sub = newSubject();
		String id = submit(sub, number());
		mvc.perform(as(get("/api/v1/professionals/me"), sub)).andExpect(jsonPath("$.status").value("SUBMITTED"))
				.andExpect(jsonPath("$.bookable").value(false));
		// The applicant cannot reach any decision route.
		mvc.perform(json(as(post("/api/v1/admin/professional-verifications/" + id + "/decision"), sub), approve()))
				.andExpect(status().isForbidden());
		mvc.perform(as(get("/api/v1/admin/professional-verifications/" + id), sub)).andExpect(status().isForbidden());
	}

	@Test
	void anOfficerApproves_withEvidence_andOnlyThenIsTheProfessionalBookable() throws Exception {
		String sub = newSubject();
		String reg = number();
		String id = submit(sub, reg);
		String officer = officer();

		mvc.perform(as(get("/api/v1/admin/professional-verifications"), officer)).andExpect(status().isOk())
				.andExpect(jsonPath("$[?(@.id=='%s')]".formatted(id)).exists());
		mvc.perform(as(get("/api/v1/admin/professional-verifications/" + id), officer)).andExpect(status().isOk())
				.andExpect(jsonPath("$.registrationNumber").value(reg)).andExpect(jsonPath("$.authority").value("TNMC"));
		assertThat(jdbc.queryForObject("select count(*) from audit.audit_events where action = "
				+ "'PROFESSIONAL_REGISTRATION_VIEWED' and resource_id = ?", Long.class, id)).isEqualTo(1);

		mvc.perform(json(as(post("/api/v1/admin/professional-verifications/" + id + "/decision"), officer),
				"{\"decision\":\"APPROVE\"}")).andExpect(status().isUnprocessableContent());
		mvc.perform(as(get("/api/v1/professionals/me"), sub)).andExpect(jsonPath("$.bookable").value(false));

		mvc.perform(json(as(post("/api/v1/admin/professional-verifications/" + id + "/decision"), officer), approve()))
				.andExpect(status().isOk()).andExpect(jsonPath("$.status").value("VERIFIED"));
		mvc.perform(as(get("/api/v1/professionals/me"), sub)).andExpect(jsonPath("$.status").value("VERIFIED"))
				.andExpect(jsonPath("$.bookable").value(true))
				.andExpect(jsonPath("$.statusLabel").value("Verified by the platform"))
				.andExpect(jsonPath("$.registrationNumberMasked").value("***" + reg.substring(reg.length() - 3)));
		// A second decision on the same application is refused.
		mvc.perform(json(as(post("/api/v1/admin/professional-verifications/" + id + "/decision"), officer),
				"{\"decision\":\"REJECT\",\"reason\":\"Changed my mind afterwards\"}")).andExpect(status().isConflict());
	}

	@Test
	void twoOfficersDecidingAtOnce_haveExactlyOneWinner() throws Exception {
		String id = submit(newSubject(), number());
		String first = officer();
		String second = officer();
		String url = "/api/v1/admin/professional-verifications/" + id + "/decision";
		var pool = java.util.concurrent.Executors.newFixedThreadPool(2);
		try {
			var latch = new java.util.concurrent.CountDownLatch(1);
			java.util.concurrent.Callable<Integer> approveBy1 = () -> {
				latch.await();
				return mvc.perform(json(as(post(url), first), approve())).andReturn().getResponse().getStatus();
			};
			java.util.concurrent.Callable<Integer> rejectBy2 = () -> {
				latch.await();
				return mvc.perform(json(as(post(url), second),
						"{\"decision\":\"REJECT\",\"reason\":\"Number is not on the register\"}")).andReturn().getResponse().getStatus();
			};
			var a = pool.submit(approveBy1);
			var b = pool.submit(rejectBy2);
			latch.countDown();
			assertThat(java.util.List.of(a.get(), b.get())).containsExactlyInAnyOrder(200, 409);
		}
		finally {
			pool.shutdownNow();
		}
		assertThat(jdbc.queryForObject("select count(*) from professionals.professional_verification_events where professional_id = ?::uuid and event_type like 'DECISION_%'",
				Long.class, id)).isEqualTo(1);
	}

	@Test
	void anOfficerCannotDecideTheirOwnApplication() throws Exception {
		String sub = newSubject();
		grant(sub, Role.VERIFICATION_OFFICER);
		String id = submit(sub, number());
		mvc.perform(json(as(post("/api/v1/admin/professional-verifications/" + id + "/decision"), sub), approve()))
				.andExpect(status().isForbidden());
		mvc.perform(as(get("/api/v1/professionals/me"), sub)).andExpect(jsonPath("$.status").value("SUBMITTED"));
	}

	@Test
	void rejectionAndInfoRequests_needAReason_andInfoCanBeAnswered() throws Exception {
		String sub = newSubject();
		String id = submit(sub, number());
		String officer = officer();
		String url = "/api/v1/admin/professional-verifications/" + id + "/decision";
		mvc.perform(json(as(post(url), officer), "{\"decision\":\"REJECT\"}")).andExpect(status().isUnprocessableContent());
		mvc.perform(json(as(post(url), officer), "{\"decision\":\"MAYBE\"}")).andExpect(status().isBadRequest());
		mvc.perform(json(as(post(url), officer), "{\"decision\":\"REQUEST_INFO\",\"reason\":\"Please give your council id\"}"))
				.andExpect(status().isOk()).andExpect(jsonPath("$.status").value("INFO_REQUESTED"));
		mvc.perform(as(get("/api/v1/professionals/me"), sub)).andExpect(jsonPath("$.statusLabel")
				.value("More information needed"));
		mvc.perform(json(as(post("/api/v1/professionals/me/resubmission"), sub), "{\"qualificationSummary\":\"RN, council id 123\"}"))
				.andExpect(status().isOk()).andExpect(jsonPath("$.status").value("SUBMITTED"));
		// Answering again, when nothing was asked, is refused.
		mvc.perform(json(as(post("/api/v1/professionals/me/resubmission"), sub), "{}")).andExpect(status().isConflict());
		mvc.perform(json(as(post(url), officer), "{\"decision\":\"REJECT\",\"reason\":\"Number is not on the register\"}"))
				.andExpect(status().isOk()).andExpect(jsonPath("$.status").value("REJECTED"));
		mvc.perform(as(get("/api/v1/professionals/me"), sub)).andExpect(jsonPath("$.bookable").value(false));
	}

	@Test
	void twoAccountsClaimingOneNumber_areFlagged_andOnlyOneCanBeVerified() throws Exception {
		String reg = number();
		String first = newSubject();
		String second = newSubject();
		String id1 = submit(first, reg);
		String id2 = submit(second, reg);
		assertThat(jdbc.queryForObject("select duplicate_claim from professionals.professional_profiles where id = ?::uuid",
				Boolean.class, id2)).isTrue();
		String officer = officer();
		mvc.perform(json(as(post("/api/v1/admin/professional-verifications/" + id1 + "/decision"), officer), approve()))
				.andExpect(status().isOk());
		mvc.perform(json(as(post("/api/v1/admin/professional-verifications/" + id2 + "/decision"), officer), approve()))
				.andExpect(status().isConflict());
		mvc.perform(as(get("/api/v1/professionals/me"), second)).andExpect(jsonPath("$.status").value("SUBMITTED"))
				.andExpect(jsonPath("$.bookable").value(false));
	}

	@Test
	void aLookupCannotBeReused_orBorrowed_orFaked() throws Exception {
		String owner = newSubject();
		String other = newSubject();
		String lookup = lookup(owner, number());
		String submit = "{\"lookupId\":\"%s\",\"displayName\":\"Neema Kimaro\"}".formatted(lookup);
		mvc.perform(json(as(post("/api/v1/professionals/submissions"), other), submit)).andExpect(status().isNotFound());
		mvc.perform(json(as(post("/api/v1/professionals/submissions"), owner), submit)).andExpect(status().isCreated());
		mvc.perform(json(as(post("/api/v1/professionals/submissions"), owner), submit)).andExpect(status().isConflict());
		mvc.perform(json(as(post("/api/v1/professionals/submissions"), other),
				"{\"lookupId\":\"%s\",\"displayName\":\"Neema Kimaro\"}".formatted(UUID.randomUUID())))
				.andExpect(status().isNotFound());
	}

	@Test
	void fieldsTheApplicantMustNotSet_areRejected() throws Exception {
		String sub = newSubject();
		String lookup = lookup(sub, number());
		mvc.perform(json(as(post("/api/v1/professionals/submissions"), sub), """
				{"lookupId":"%s","displayName":"Neema Kimaro","status":"VERIFIED","authorityCode":"MCT","verified":true,
				 "licenceValidTo":"2099-01-01"}""".formatted(lookup))).andExpect(status().isBadRequest());
		mvc.perform(as(get("/api/v1/professionals/me"), sub)).andExpect(status().isNotFound());
	}

	@Test
	void badRegistrationNumbersAndProfessions_areRefused() throws Exception {
		String sub = newSubject();
		for (String bad : new String[] { "A", "'; DROP TABLE x;--", "<script>", "x".repeat(41) }) {
			var r = mvc.perform(json(as(post("/api/v1/professional-registry/lookups"), sub), """
					{"profession":"NURSE","jurisdiction":"TZ-MAINLAND","registrationNumber":"%s"}""".formatted(bad)));
			assertThat(r.andReturn().getResponse().getStatus()).as(bad).isIn(400, 422);
			assertThat(body(r)).doesNotContain("DROP TABLE").doesNotContain("<script>");
		}
		mvc.perform(json(as(post("/api/v1/professional-registry/lookups"), sub), """
				{"profession":"WIZARD","jurisdiction":"TZ-MAINLAND","registrationNumber":"TNMC/123456"}"""))
				.andExpect(status().isUnprocessableContent());
	}

	@Test
	void suspension_removesBookability_atOnce() throws Exception {
		String sub = newSubject();
		String id = submit(sub, number());
		String officer = officer();
		mvc.perform(json(as(post("/api/v1/admin/professional-verifications/" + id + "/decision"), officer), approve()))
				.andExpect(status().isOk());
		mvc.perform(as(get("/api/v1/professionals/me"), sub)).andExpect(jsonPath("$.bookable").value(true));
		mvc.perform(json(as(post("/api/v1/admin/professional-verifications/" + id + "/suspension"), officer), "{\"reason\":\"Complaint under investigation\"}"))
				.andExpect(status().isOk());
		mvc.perform(as(get("/api/v1/professionals/me"), sub)).andExpect(jsonPath("$.bookable").value(false))
				.andExpect(jsonPath("$.status").value("SUSPENDED"));
	}

	@Test
	void aLapsedLicence_stopsBookability_withoutAnyJobRunning() throws Exception {
		String sub = newSubject();
		String id = submit(sub, number());
		mvc.perform(json(as(post("/api/v1/admin/professional-verifications/" + id + "/decision"), officer()), approve()))
				.andExpect(status().isOk());
		jdbc.update("update professionals.professional_registrations set valid_to = current_date - 1 where professional_id = ?::uuid", id);
		mvc.perform(as(get("/api/v1/professionals/me"), sub)).andExpect(jsonPath("$.status").value("VERIFIED"))
				.andExpect(jsonPath("$.bookable").value(false));
	}

	@Test
	void theRegistrationNumber_isStoredEncrypted_andEveryDecisionLeavesAnUneditableEvent() throws Exception {
		String reg = number();
		String id = submit(newSubject(), reg);
		String stored = jdbc.queryForObject(
				"select registration_number_enc from professionals.professional_registrations where professional_id = ?::uuid",
				String.class, id);
		assertThat(stored).doesNotContain(reg).startsWith("k1:");
		assertThat(jdbc.queryForObject("select r::text from professionals.professional_registrations r "
				+ "where professional_id = ?::uuid", String.class, id)).doesNotContain(reg);
		assertThat(jdbc.queryForObject("select count(*) from professionals.registry_lookups where registration_number_enc like ?",
				Long.class, "%" + reg + "%")).isZero();
		assertThat(jdbc.queryForObject("select count(*) from professionals.professional_verification_events "
				+ "where professional_id = ?::uuid", Long.class, id)).isEqualTo(1);
		assertThatThrownBy(() -> jdbc.update("update professionals.professional_verification_events set reason = 'x'"))
				.isInstanceOf(DataAccessException.class);
		assertThatThrownBy(() -> jdbc.update("delete from professionals.professional_verification_events"))
				.isInstanceOf(DataAccessException.class);
	}
}
