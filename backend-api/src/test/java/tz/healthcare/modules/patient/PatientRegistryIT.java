package tz.healthcare.modules.patient;

import static org.assertj.core.api.Assertions.assertThat;
import static org.springframework.test.web.servlet.request.MockMvcRequestBuilders.get;
import static org.springframework.test.web.servlet.request.MockMvcRequestBuilders.post;
import static org.springframework.test.web.servlet.result.MockMvcResultMatchers.jsonPath;
import static org.springframework.test.web.servlet.result.MockMvcResultMatchers.status;

import java.util.UUID;

import org.junit.jupiter.api.Test;

import tz.healthcare.IntegrationTestBase;

/** Threat model PHASE1_THREAT_MODEL.md: patient input, ownership (IDOR), mass assignment, consent. */
class PatientRegistryIT extends IntegrationTestBase {

	private static String registration(String name, String phone) {
		return """
				{"legalName":"%s","dateOfBirth":"1990-05-01","phone":"%s","preferredLanguage":"sw",
				 "privacyNoticeVersion":"test-1"}""".formatted(name, phone);
	}

	@Test
	void registration_createsAProfile_andTheResponseCarriesNoPersonalData() throws Exception {
		String sub = newSubject();
		var result = mvc.perform(json(as(post("/api/v1/patients/me"), sub), registration("Asha Mwakyusa", "+255712345678")))
				.andExpect(status().isCreated()).andExpect(jsonPath("$.status").value("ACTIVE"));
		assertThat(read(result, "$.patientId")).matches("^PTZ-[0-9A-HJKMNP-TV-Z]{5}-[0-9A-HJKMNP-TV-Z]{5}$");
		assertThat(body(result)).doesNotContain("Asha").doesNotContain("255712345678").doesNotContain("1990");
		mvc.perform(as(get("/api/v1/patients/me"), sub)).andExpect(status().isOk())
				.andExpect(jsonPath("$.patientId").value(read(result, "$.patientId")));
	}

	@Test
	void theOwner_canReadTheirIdentity_andEachReadIsAudited() throws Exception {
		String sub = newSubject();
		UUID user = userId(sub);
		mvc.perform(json(as(post("/api/v1/patients/me"), sub), registration("Asha Mwakyusa", "+255 712 345 678")))
				.andExpect(status().isCreated());
		mvc.perform(as(get("/api/v1/patients/me/identity"), sub)).andExpect(status().isOk())
				.andExpect(jsonPath("$.legalName").value("Asha Mwakyusa"))
				.andExpect(jsonPath("$.dateOfBirth").value("1990-05-01"))
				.andExpect(jsonPath("$.phone").value("+255712345678"));
		assertThat(auditCount("PATIENT_IDENTITY_READ", user)).isEqualTo(1);
		assertThat(auditCount("PATIENT_REGISTERED", user)).isEqualTo(1);
	}

	@Test
	void noCallerCanReachAnotherPatientsRecord_becauseNoRouteTakesAnId() throws Exception {
		String a = newSubject();
		String b = newSubject();
		mvc.perform(json(as(post("/api/v1/patients/me"), a), registration("Asha Mwakyusa", "+255712345678")))
				.andExpect(status().isCreated());
		// B has no record: B sees "not found", never A's data.
		mvc.perform(as(get("/api/v1/patients/me"), b)).andExpect(status().isNotFound());
		mvc.perform(as(get("/api/v1/patients/me/identity"), b)).andExpect(status().isNotFound());
		// B registers separately and sees only B's own identity.
		mvc.perform(json(as(post("/api/v1/patients/me"), b), registration("Baraka Joseph", "+255755000111")))
				.andExpect(status().isCreated());
		mvc.perform(as(get("/api/v1/patients/me/identity"), b)).andExpect(jsonPath("$.legalName").value("Baraka Joseph"));
		// Guessing ids in the path finds no route.
		mvc.perform(as(get("/api/v1/patients/" + UUID.randomUUID()), b)).andExpect(status().isNotFound());
		mvc.perform(as(get("/api/v1/patients/PTZ-AAAAA-AAAAA/identity"), b)).andExpect(status().isNotFound());
	}

	@Test
	void registeringTwice_isAConflict_andKeepsTheFirstRecord() throws Exception {
		String sub = newSubject();
		mvc.perform(json(as(post("/api/v1/patients/me"), sub), registration("Asha Mwakyusa", "+255712345678")))
				.andExpect(status().isCreated());
		mvc.perform(json(as(post("/api/v1/patients/me"), sub), registration("Someone Else", "+255700000000")))
				.andExpect(status().isConflict());
		mvc.perform(as(get("/api/v1/patients/me/identity"), sub)).andExpect(jsonPath("$.legalName").value("Asha Mwakyusa"));
	}

	@Test
	void extraFields_areRejected_soNobodyCanSetTheirOwnIdOrStatus() throws Exception {
		String sub = newSubject();
		String evil = """
				{"legalName":"Asha Mwakyusa","dateOfBirth":"1990-05-01","phone":"+255712345678","preferredLanguage":"sw",
				 "privacyNoticeVersion":"test-1","patientId":"PTZ-AAAAA-AAAAA","status":"ACTIVE","userId":"%s"}"""
				.formatted(UUID.randomUUID());
		mvc.perform(json(as(post("/api/v1/patients/me"), sub), evil)).andExpect(status().isBadRequest());
		mvc.perform(as(get("/api/v1/patients/me"), sub)).andExpect(status().isNotFound());
	}

	@Test
	void consent_mustNameTheCurrentNoticeVersion() throws Exception {
		String sub = newSubject();
		String stale = registration("Asha Mwakyusa", "+255712345678").replace("test-1", "old-0");
		mvc.perform(json(as(post("/api/v1/patients/me"), sub), stale)).andExpect(status().isUnprocessableContent());
		mvc.perform(json(as(post("/api/v1/patients/me"), sub),
				"{\"legalName\":\"Asha Mwakyusa\",\"dateOfBirth\":\"1990-05-01\",\"phone\":\"+255712345678\",\"preferredLanguage\":\"sw\"}"))
				.andExpect(status().isBadRequest());
		mvc.perform(as(get("/api/v1/patients/me"), sub)).andExpect(status().isNotFound());
	}

	@Test
	void invalidInput_isRefused_withoutEchoingIt() throws Exception {
		String sub = newSubject();
		String[] bodies = {
				registration("<script>alert(1)</script>", "+255712345678"),
				registration("Robert'); DROP TABLE patients.patient_profiles;--", "+255712345678"),
				registration("Asha Mwakyusa", "0712345678"),
				registration("Asha Mwakyusa", "+255712345678").replace("1990-05-01", "2999-01-01"),
				registration("Asha Mwakyusa", "+255712345678").replace("\"sw\"", "\"zz\""),
				"{}", "[]", "not json", "" };
		for (String bad : bodies) {
			var result = mvc.perform(json(as(post("/api/v1/patients/me"), sub), bad));
			int code = result.andReturn().getResponse().getStatus();
			assertThat(code).as(bad).isIn(400, 422);
			assertThat(body(result)).doesNotContain("script").doesNotContain("DROP TABLE");
		}
		assertThat(jdbc.queryForObject("select count(*) from patients.patient_profiles", Long.class)).isNotNull();
	}

	@Test
	void signIn_isRequired() throws Exception {
		mvc.perform(post("/api/v1/patients/me")).andExpect(status().isUnauthorized());
		mvc.perform(get("/api/v1/patients/me")).andExpect(status().isUnauthorized());
		mvc.perform(get("/api/v1/patients/me/identity")).andExpect(status().isUnauthorized());
	}
}
