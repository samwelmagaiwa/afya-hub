package tz.healthcare.modules.compliance;

import static org.assertj.core.api.Assertions.assertThat;
import static org.springframework.test.web.servlet.request.MockMvcRequestBuilders.get;
import static org.springframework.test.web.servlet.request.MockMvcRequestBuilders.post;
import static org.springframework.test.web.servlet.result.MockMvcResultMatchers.status;

import org.junit.jupiter.api.Test;

import tz.healthcare.IntegrationTestBase;

/** Threat model PHASE1_THREAT_MODEL.md: personal data is encrypted at rest and never appears in audit rows or error responses. */
class DataLeakageIT extends IntegrationTestBase {

	@Test
	void identity_isEncryptedAtRest_andAbsentFromAuditAndErrors() throws Exception {
		String sub = newSubject();
		String name = "Zawadi Ng'wanakilala";
		String phone = "+255784123987";
		mvc.perform(json(as(post("/api/v1/patients/me"), sub), """
				{"legalName":"%s","dateOfBirth":"1987-03-14","phone":"%s","preferredLanguage":"en",
				 "privacyNoticeVersion":"test-1"}""".formatted(name, phone))).andExpect(status().isCreated());
		mvc.perform(as(get("/api/v1/patients/me/identity"), sub)).andExpect(status().isOk());

		for (String table : new String[] { "patients.patient_identity", "patients.patient_profiles", "audit.audit_events",
				"identity.users" }) {
			String all = String.join("\n", jdbc.queryForList("select t::text from " + table + " t", String.class));
			assertThat(all).as(table).doesNotContain("Zawadi").doesNotContain("Ng'wanakilala")
					.doesNotContain("784123987").doesNotContain("1987-03-14");
		}
		assertThat(jdbc.queryForObject("select count(*) from patients.patient_identity where phone_enc like 'k1:%'",
				Long.class)).isPositive();
	}

	@Test
	void aCiphertextMovedToAnotherPatient_doesNotDecrypt() throws Exception {
		String a = newSubject();
		String b = newSubject();
		String body = """
				{"legalName":"%s","dateOfBirth":"1987-03-14","phone":"+255784123987","preferredLanguage":"en",
				 "privacyNoticeVersion":"test-1"}""";
		mvc.perform(json(as(post("/api/v1/patients/me"), a), body.formatted("Asha Mwakyusa"))).andExpect(status().isCreated());
		mvc.perform(json(as(post("/api/v1/patients/me"), b), body.formatted("Baraka Joseph"))).andExpect(status().isCreated());
		mvc.perform(as(get("/api/v1/patients/me/identity"), b)).andExpect(status().isOk());
		// An attacker with database write access copies A's encrypted name over B's.
		jdbc.update("""
				update patients.patient_identity set legal_name_enc = (
				    select i.legal_name_enc from patients.patient_identity i
				    join patients.patient_profiles p on p.id = i.patient_id
				    join identity.users u on u.id = p.user_id where u.keycloak_subject = ?)
				where patient_id = (select p.id from patients.patient_profiles p
				    join identity.users u on u.id = p.user_id where u.keycloak_subject = ?)""", a, b);
		var response = mvc.perform(as(get("/api/v1/patients/me/identity"), b)).andExpect(status().isInternalServerError());
		assertThat(body(response)).doesNotContain("Asha").doesNotContain("Baraka").doesNotContain("Decryption");
	}

	@Test
	void validationErrors_doNotEchoTheValuesSent() throws Exception {
		String sub = newSubject();
		var r = mvc.perform(json(as(post("/api/v1/patients/me"), sub), """
				{"legalName":"x","dateOfBirth":"1987-03-14","phone":"SECRET-PHONE-VALUE-123","preferredLanguage":"en",
				 "privacyNoticeVersion":"test-1"}"""));
		assertThat(body(r)).doesNotContain("SECRET-PHONE-VALUE-123");
	}
}
