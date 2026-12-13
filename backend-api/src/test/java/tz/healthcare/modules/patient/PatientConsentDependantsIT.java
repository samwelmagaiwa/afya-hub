package tz.healthcare.modules.patient;

import static org.assertj.core.api.Assertions.assertThat;
import static org.springframework.test.web.servlet.request.MockMvcRequestBuilders.delete;
import static org.springframework.test.web.servlet.request.MockMvcRequestBuilders.get;
import static org.springframework.test.web.servlet.request.MockMvcRequestBuilders.post;
import static org.springframework.test.web.servlet.result.MockMvcResultMatchers.jsonPath;
import static org.springframework.test.web.servlet.result.MockMvcResultMatchers.status;

import java.time.LocalDate;
import java.util.UUID;

import org.junit.jupiter.api.Test;
import org.springframework.jdbc.BadSqlGrammarException;

import tz.healthcare.IntegrationTestBase;

/**
 * See PHASE1_THREAT_MODEL.md (consent and dependants): consent is purpose-specific, versioned and append-only;
 * dependants are found only through the guardian, are minors with a declared (never verified) authority that
 * expires, and their identity is encrypted and read only through an audited route.
 */
class PatientConsentDependantsIT extends IntegrationTestBase {

	private String patient() throws Exception {
		String sub = newSubject();
		mvc.perform(json(as(post("/api/v1/patients/me"), sub), """
				{"legalName":"Asha Mwakyusa","dateOfBirth":"1990-05-01","phone":"+255%d","preferredLanguage":"sw",
				 "privacyNoticeVersion":"test-1"}""".formatted(700000000L + (long) (Math.random() * 99999999))))
				.andExpect(status().isCreated());
		return sub;
	}

	private static String child(String name, LocalDate dob, String relationship) {
		return "{\"legalName\":\"%s\",\"dateOfBirth\":\"%s\",\"relationship\":\"%s\"}".formatted(name, dob, relationship);
	}

	// ---- consent ----

	@Test
	void consent_isPurposeSpecific_versioned_andWithdrawalKeepsTheHistory() throws Exception {
		String sub = patient();
		mvc.perform(as(get("/api/v1/patients/me/consents"), sub)).andExpect(status().isOk())
				.andExpect(jsonPath("$.length()").value(2)).andExpect(jsonPath("$[0].status").value("NOT_SET"));

		mvc.perform(json(as(post("/api/v1/patients/me/consents"), sub),
				"{\"purpose\":\"NOTIFICATIONS\",\"granted\":true,\"noticeVersion\":\"test-1\"}")).andExpect(status().isOk())
				.andExpect(jsonPath("$[?(@.purpose=='NOTIFICATIONS')].status").value("GRANTED"))
				.andExpect(jsonPath("$[?(@.purpose=='SERVICE_IMPROVEMENT')].status").value("NOT_SET"));
		// the same answer again adds nothing
		mvc.perform(json(as(post("/api/v1/patients/me/consents"), sub),
				"{\"purpose\":\"NOTIFICATIONS\",\"granted\":true,\"noticeVersion\":\"test-1\"}")).andExpect(status().isOk());
		mvc.perform(json(as(post("/api/v1/patients/me/consents"), sub), "{\"purpose\":\"NOTIFICATIONS\",\"granted\":false}"))
				.andExpect(status().isOk()).andExpect(jsonPath("$[?(@.purpose=='NOTIFICATIONS')].status").value("WITHDRAWN"));
		assertThat(jdbc.queryForObject("select count(*) from patients.consent_records", Long.class)).isGreaterThanOrEqualTo(2);
		// withdrawing something never granted records nothing
		mvc.perform(json(as(post("/api/v1/patients/me/consents"), sub), "{\"purpose\":\"SERVICE_IMPROVEMENT\",\"granted\":false}"))
				.andExpect(status().isOk()).andExpect(jsonPath("$[?(@.purpose=='SERVICE_IMPROVEMENT')].status").value("NOT_SET"));
	}

	@Test
	void consent_refusesAStaleNoticeUnknownPurposesAndExtraFields_andNeedsAProfile() throws Exception {
		String sub = patient();
		for (String bad : new String[] { "{\"purpose\":\"NOTIFICATIONS\",\"granted\":true,\"noticeVersion\":\"old\"}",
				"{\"purpose\":\"NOTIFICATIONS\",\"granted\":true}", "{\"purpose\":\"SELL_DATA\",\"granted\":true,\"noticeVersion\":\"test-1\"}",
				"{\"purpose\":\"NOTIFICATIONS\",\"granted\":\"yes\",\"noticeVersion\":\"test-1\"}",
				"{\"purpose\":\"NOTIFICATIONS\",\"granted\":true,\"noticeVersion\":\"test-1\",\"patientId\":\"x\"}" }) {
			int code = mvc.perform(json(as(post("/api/v1/patients/me/consents"), sub), bad)).andReturn().getResponse().getStatus();
			assertThat(code).as(bad).isIn(400, 422);
		}
		mvc.perform(as(get("/api/v1/patients/me/consents"), newSubject())).andExpect(status().isNotFound());
		mvc.perform(get("/api/v1/patients/me/consents")).andExpect(status().isUnauthorized());
	}

	@Test
	void consentOfOnePatient_isNeverVisibleToAnother_andTheRecordsCannotBeEdited() throws Exception {
		String a = patient();
		String b = patient();
		mvc.perform(json(as(post("/api/v1/patients/me/consents"), a),
				"{\"purpose\":\"NOTIFICATIONS\",\"granted\":true,\"noticeVersion\":\"test-1\"}")).andExpect(status().isOk());
		mvc.perform(as(get("/api/v1/patients/me/consents"), b)).andExpect(jsonPath("$[0].status").value("NOT_SET"))
				.andExpect(jsonPath("$[1].status").value("NOT_SET"));
		var thrown = org.assertj.core.api.Assertions.catchThrowable(
				() -> jdbc.update("update patients.consent_records set status = 'WITHDRAWN'"));
		assertThat(thrown).isInstanceOf(BadSqlGrammarException.class);
		assertThat(org.assertj.core.api.Assertions.catchThrowable(() -> jdbc.update("delete from patients.consent_records")))
				.isInstanceOf(BadSqlGrammarException.class);
	}

	// ---- dependants ----

	@Test
	void aGuardianAddsAChild_whoGetsASeparatePatientId_andTheListCarriesNoPersonalData() throws Exception {
		String sub = patient();
		LocalDate dob = LocalDate.now().minusYears(6);
		var created = mvc.perform(json(as(post("/api/v1/patients/me/dependants"), sub), child("Zawadi Mwakyusa", dob, "CHILD")))
				.andExpect(status().isCreated()).andExpect(jsonPath("$.authorityStatus").value("DECLARED"))
				.andExpect(jsonPath("$.accessScope").value("BOOKING")).andExpect(jsonPath("$.inForce").value(true));
		String id = read(created, "$.id");
		String childPublicId = read(created, "$.patientId");
		assertThat(childPublicId).matches("^PTZ-[0-9A-HJKMNP-TV-Z]{5}-[0-9A-HJKMNP-TV-Z]{5}$");
		String ownId = read(mvc.perform(as(get("/api/v1/patients/me"), sub)), "$.patientId");
		assertThat(childPublicId).isNotEqualTo(ownId);
		assertThat(body(created)).doesNotContain("Zawadi").doesNotContain(String.valueOf(dob.getYear()));
		assertThat(body(mvc.perform(as(get("/api/v1/patients/me/dependants"), sub)))).doesNotContain("Zawadi")
				.contains(childPublicId);
		// valid for at most a year
		assertThat(LocalDate.parse(read(created, "$.validUntil"))).isBeforeOrEqualTo(LocalDate.now().plusYears(1));
		// the identity route returns it and is audited
		UUID user = userId(sub);
		mvc.perform(as(get("/api/v1/patients/me/dependants/" + id + "/identity"), sub)).andExpect(status().isOk())
				.andExpect(jsonPath("$.legalName").value("Zawadi Mwakyusa")).andExpect(jsonPath("$.dateOfBirth").value(dob.toString()));
		assertThat(auditCount("DEPENDANT_IDENTITY_READ", user)).isEqualTo(1);
		assertThat(auditCount("DEPENDANT_ADDED", user)).isEqualTo(1);
		// encrypted at rest
		assertThat(jdbc.queryForObject("select legal_name_enc from patients.dependants where id = ?::uuid", String.class, id))
				.doesNotContain("Zawadi");
	}

	@Test
	void aDependantOfAnotherAccount_isNotFoundForEveryRoute() throws Exception {
		String owner = patient();
		String other = patient();
		String id = read(mvc.perform(json(as(post("/api/v1/patients/me/dependants"), owner),
				child("Zawadi Mwakyusa", LocalDate.now().minusYears(6), "CHILD"))).andExpect(status().isCreated()), "$.id");
		mvc.perform(as(get("/api/v1/patients/me/dependants/" + id + "/identity"), other)).andExpect(status().isNotFound());
		mvc.perform(as(delete("/api/v1/patients/me/dependants/" + id), other)).andExpect(status().isNotFound());
		mvc.perform(as(get("/api/v1/patients/me/dependants"), other)).andExpect(jsonPath("$").isEmpty());
		mvc.perform(as(get("/api/v1/patients/me/dependants/" + UUID.randomUUID() + "/identity"), other)).andExpect(status().isNotFound());
		mvc.perform(as(get("/api/v1/patients/me/dependants"), newSubject())).andExpect(status().isNotFound());
	}

	@Test
	void adultsFutureBirthsBadRelationshipsAndExtraFields_areRefused() throws Exception {
		String sub = patient();
		LocalDate child = LocalDate.now().minusYears(6);
		for (String bad : new String[] { child("Adult Person", LocalDate.now().minusYears(30), "CHILD"),
				child("Just Eighteen", LocalDate.now().minusYears(18), "CHILD"),
				child("Not Born Yet", LocalDate.now().plusDays(2), "CHILD"), child("Ok Name", child, "FRIEND"),
				child("<script>x</script>", child, "CHILD"), child("A", child, "CHILD"),
				child("Ok Name", child, "CHILD").replace("}", ",\"authorityStatus\":\"VERIFIED\"}"),
				child("Ok Name", child, "CHILD").replace("}", ",\"accessScope\":\"RECORDS\"}") }) {
			int code = mvc.perform(json(as(post("/api/v1/patients/me/dependants"), sub), bad)).andReturn().getResponse().getStatus();
			assertThat(code).as(bad).isIn(400, 422);
		}
		mvc.perform(as(get("/api/v1/patients/me/dependants"), sub)).andExpect(jsonPath("$").isEmpty());
	}

	@Test
	void theDeclarationNeverOutlivesTheEighteenthBirthday_andRemovalEndsIt() throws Exception {
		String sub = patient();
		LocalDate dob = LocalDate.now().minusYears(18).plusDays(40);   // turns 18 in 40 days
		var created = mvc.perform(json(as(post("/api/v1/patients/me/dependants"), sub), child("Almost Adult", dob, "WARD")))
				.andExpect(status().isCreated());
		assertThat(LocalDate.parse(read(created, "$.validUntil"))).isEqualTo(dob.plusYears(18).minusDays(1));
		String id = read(created, "$.id");
		mvc.perform(as(delete("/api/v1/patients/me/dependants/" + id), sub)).andExpect(status().isOk())
				.andExpect(jsonPath("$.status").value("REMOVED")).andExpect(jsonPath("$.inForce").value(false));
		mvc.perform(as(delete("/api/v1/patients/me/dependants/" + id), sub)).andExpect(status().isConflict());
		// an expired declaration is no longer in force
		String sub2 = patient();
		String id2 = read(mvc.perform(json(as(post("/api/v1/patients/me/dependants"), sub2),
				child("Zawadi Mwakyusa", LocalDate.now().minusYears(5), "CHILD"))).andExpect(status().isCreated()), "$.id");
		jdbc.update("update patients.dependants set valid_until = current_date - 1 where id = ?::uuid", id2);
		mvc.perform(as(get("/api/v1/patients/me/dependants"), sub2)).andExpect(jsonPath("$[0].inForce").value(false));
	}

	@Test
	void aGuardianCannotHoldMoreThanTenActiveDependants() throws Exception {
		String sub = patient();
		String guardian = jdbc.queryForObject("select id::text from patients.patient_profiles where user_id = ?::uuid",
				String.class, userId(sub).toString());
		// Nine are seeded directly: the rate limit (10 writes a minute) would stop a loop through the API.
		for (int i = 0; i < 9; i++) {
			jdbc.update("""
					insert into patients.dependants (id, guardian_patient_id, patient_public_id, legal_name_enc,
					    date_of_birth_enc, relationship, valid_until)
					values (?::uuid, ?::uuid, ?, 'x', 'x', 'CHILD', current_date + 30)""", UUID.randomUUID().toString(),
					guardian, "PTZ-SEED" + i + "-00000");
		}
		mvc.perform(json(as(post("/api/v1/patients/me/dependants"), sub), child("Tenth Child", LocalDate.now().minusYears(5), "CHILD")))
				.andExpect(status().isCreated());
		mvc.perform(json(as(post("/api/v1/patients/me/dependants"), sub), child("One More", LocalDate.now().minusYears(5), "CHILD")))
				.andExpect(status().isUnprocessableContent());
	}
}
