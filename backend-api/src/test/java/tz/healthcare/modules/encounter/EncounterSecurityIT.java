package tz.healthcare.modules.encounter;

import static org.assertj.core.api.Assertions.assertThat;
import static org.springframework.test.web.servlet.request.MockMvcRequestBuilders.delete;
import static org.springframework.test.web.servlet.request.MockMvcRequestBuilders.get;
import static org.springframework.test.web.servlet.request.MockMvcRequestBuilders.post;
import static org.springframework.test.web.servlet.result.MockMvcResultMatchers.jsonPath;
import static org.springframework.test.web.servlet.result.MockMvcResultMatchers.status;

import java.util.UUID;

import org.junit.jupiter.api.Test;
import org.springframework.mock.web.MockHttpServletResponse;
import org.springframework.test.context.TestPropertySource;

import tz.healthcare.shared.security.Role;

/** Who can reach clinical content, and what every read leaves behind (threat model E1, E3 to E6, E14, E17). */
// The limiter is off so many requests from one test user reach the rules under test; EncounterLimitsIT proves the limits.
@TestPropertySource(properties = "afya.rate-limit.enabled=false")
class EncounterSecurityIT extends EncounterTestBase {

	private static final String SECRET = "Positive for malaria, patient is HIV counselled";

	private String visitWithNote(Visit v) throws Exception {
		return read(write(v.clinic().nurse(), v.encounter(), "NOTE", SECRET, key()).andExpect(status().isCreated()), "$.id");
	}

	@Test
	void anotherProfessionalCannotReadOrWrite() throws Exception {
		Visit v = visit();
		visitWithNote(v);
		Clinic other = clinic();
		mvc.perform(as(get("/api/v1/encounters/" + v.encounter()), other.nurse())).andExpect(status().isNotFound());
		records(other.nurse(), v.encounter()).andExpect(status().isNotFound());
		write(other.nurse(), v.encounter(), "NOTE", "intruder", key()).andExpect(status().isNotFound());
		complete(other.nurse(), v.encounter()).andExpect(status().isNotFound());
		assertThat(jdbc.queryForObject("select count(*) from encounters.clinical_records where encounter_id = ?::uuid", Long.class,
				v.encounter())).isEqualTo(1);
		assertThat(jdbc.queryForObject("select status from encounters.encounters where id = ?::uuid", String.class, v.encounter()))
				.isEqualTo("IN_PROGRESS");
	}

	@Test
	void aPatientSeesOnlyTheirOwn_andCannotWrite() throws Exception {
		Visit v = visit();
		visitWithNote(v);
		mvc.perform(as(get("/api/v1/encounters/" + v.encounter()), v.patient())).andExpect(status().isOk())
				.andExpect(jsonPath("$.providerName").value("Neema Kimaro"));
		records(v.patient(), v.encounter()).andExpect(status().isOk()).andExpect(jsonPath("$.items[0].body").value(SECRET));
		String stranger = patient();
		mvc.perform(as(get("/api/v1/encounters/" + v.encounter()), stranger)).andExpect(status().isNotFound());
		records(stranger, v.encounter()).andExpect(status().isNotFound());
		write(v.patient(), v.encounter(), "NOTE", "my own addition", key()).andExpect(status().isForbidden());
		complete(v.patient(), v.encounter()).andExpect(status().isForbidden());
		start(v.patient(), v.appointment()).andExpect(status().isForbidden());
	}

	@Test
	void aStrangerAndAMissingEncounterAreIndistinguishable() throws Exception {
		Visit v = visit();
		String a = body(mvc.perform(as(get("/api/v1/encounters/" + v.encounter()), newSubject())).andExpect(status().isNotFound()));
		String b = body(mvc.perform(as(get("/api/v1/encounters/" + UUID.randomUUID()), newSubject())).andExpect(status().isNotFound()));
		assertThat(a).isEqualTo(b);
	}

	@Test
	void noStaffRoleReachesClinicalContent() throws Exception {
		Visit v = visit();
		visitWithNote(v);
		java.util.List<String> people = new java.util.ArrayList<>();
		people.add(v.clinic().owner());
		people.add(memberOf(v.clinic().facility(), "ADMIN"));
		people.add(memberOf(v.clinic().facility(), "STAFF"));
		for (Role role : Role.values()) {
			String sub = newSubject();
			grant(sub, role);
			people.add(sub);
		}
		for (String who : people) {
			mvc.perform(as(get("/api/v1/encounters/" + v.encounter()), who)).andExpect(status().isNotFound());
			records(who, v.encounter()).andExpect(status().isNotFound());
			write(who, v.encounter(), "NOTE", "staff note", key()).andExpect(status().isForbidden());
			complete(who, v.encounter()).andExpect(status().isForbidden());
			mvc.perform(as(get("/api/v1/professionals/me/encounters"), who)).andExpect(status().isForbidden());
			mvc.perform(as(get("/api/v1/patients/me/encounters"), who)).andExpect(status().isForbidden());
		}
	}

	@Test
	void aSuspendedProfessionalLosesAccess() throws Exception {
		Visit v = visit();
		visitWithNote(v);
		mvc.perform(json(as(post("/api/v1/admin/professional-verifications/" + v.clinic().professional() + "/suspension"), officer()),
				"{\"reason\":\"Complaint under investigation\"}")).andExpect(status().isOk());
		mvc.perform(as(get("/api/v1/encounters/" + v.encounter()), v.clinic().nurse())).andExpect(status().isNotFound());
		records(v.clinic().nurse(), v.encounter()).andExpect(status().isNotFound());
		write(v.clinic().nurse(), v.encounter(), "NOTE", "still writing", key()).andExpect(status().isForbidden());
		complete(v.clinic().nurse(), v.encounter()).andExpect(status().isForbidden());
		mvc.perform(as(get("/api/v1/professionals/me/encounters"), v.clinic().nurse())).andExpect(status().isForbidden());
		// the patient keeps the right to their own record
		records(v.patient(), v.encounter()).andExpect(status().isOk());
	}

	@Test
	void aGuardianLosesAccessWhenTheAuthorityEnds() throws Exception {
		Clinic c = clinic();
		String guardian = patient();
		String child = dependantOf(guardian);
		String slot = oneSlot(c, 300);
		String appointment = read(mvc.perform(json(as(post("/api/v1/appointments"), guardian),
				"{\"slotId\":\"" + slot + "\",\"dependantId\":\"" + child + "\"}").header("Idempotency-Key", key()))
				.andExpect(status().isCreated()), "$.id");
		mvc.perform(json(as(post("/api/v1/appointments/" + appointment + "/decision"), c.nurse()), "{\"decision\":\"ACCEPT\"}"))
				.andExpect(status().isOk());
		startsIn(appointment, 5);
		String encounter = read(start(c.nurse(), appointment).andExpect(status().isCreated()), "$.id");
		write(c.nurse(), encounter, "NOTE", SECRET, key()).andExpect(status().isCreated());

		records(guardian, encounter).andExpect(status().isOk());
		mvc.perform(as(get("/api/v1/patients/me/encounters"), guardian)).andExpect(jsonPath("$.length()").value(1));
		mvc.perform(as(delete("/api/v1/patients/me/dependants/" + child), guardian)).andExpect(status().isOk());
		records(guardian, encounter).andExpect(status().isNotFound());
		mvc.perform(as(get("/api/v1/encounters/" + encounter), guardian)).andExpect(status().isNotFound());
		mvc.perform(as(get("/api/v1/patients/me/encounters"), guardian)).andExpect(jsonPath("$.length()").value(0));
	}

	@Test
	void everyReadIsAudited_andNoContentIsInTheAudit() throws Exception {
		Visit v = visit();
		visitWithNote(v);
		long before = auditRows("CLINICAL_RECORD_READ", v.encounter());
		records(v.clinic().nurse(), v.encounter()).andExpect(status().isOk());
		records(v.patient(), v.encounter()).andExpect(status().isOk());
		assertThat(auditRows("CLINICAL_RECORD_READ", v.encounter())).isEqualTo(before + 2);
		mvc.perform(as(get("/api/v1/encounters/" + v.encounter()), v.patient())).andExpect(status().isOk());
		assertThat(auditRows("ENCOUNTER_READ", v.encounter())).isEqualTo(1);
		mvc.perform(as(get("/api/v1/professionals/me/encounters"), v.clinic().nurse())).andExpect(status().isOk());
		mvc.perform(as(get("/api/v1/patients/me/encounters"), v.patient())).andExpect(status().isOk());
		assertThat(auditCount("ENCOUNTER_LIST_READ", userId(v.clinic().nurse()))).isEqualTo(1);
		assertThat(auditCount("ENCOUNTER_LIST_READ", userId(v.patient()))).isEqualTo(1);
		assertThat(auditCount("CLINICAL_RECORD_READ", userId(v.patient()))).isEqualTo(1);
		// the audit holds who and what kind, never what was written
		assertThat(jdbc.queryForObject("select count(*) from audit.audit_events where details like '%malaria%' or details like '%HIV%'",
				Long.class)).isZero();
		// a read that was refused leaves no "read" entry for that caller
		String stranger = newSubject();
		records(stranger, v.encounter()).andExpect(status().isNotFound());
		assertThat(auditCount("CLINICAL_RECORD_READ", userId(stranger))).isZero();
	}

	@Test
	void listsShowOnlyTheCallersOwnEncounters() throws Exception {
		Visit a = visit();
		Visit b = visit();
		mvc.perform(as(get("/api/v1/professionals/me/encounters"), a.clinic().nurse())).andExpect(status().isOk())
				.andExpect(jsonPath("$.length()").value(1)).andExpect(jsonPath("$[0].id").value(a.encounter()));
		mvc.perform(as(get("/api/v1/patients/me/encounters"), b.patient())).andExpect(status().isOk())
				.andExpect(jsonPath("$.length()").value(1)).andExpect(jsonPath("$[0].id").value(b.encounter()));
		mvc.perform(as(get("/api/v1/patients/me/encounters"), patient())).andExpect(jsonPath("$.length()").value(0));
		mvc.perform(as(get("/api/v1/professionals/me/encounters"), a.patient())).andExpect(status().isForbidden());
	}

	@Test
	void everyRoute_refusesACallerWhoIsNotSignedIn() throws Exception {
		String id = UUID.randomUUID().toString();
		mvc.perform(post("/api/v1/appointments/" + id + "/encounter")).andExpect(status().isUnauthorized());
		mvc.perform(get("/api/v1/encounters/" + id)).andExpect(status().isUnauthorized());
		mvc.perform(get("/api/v1/encounters/" + id + "/records")).andExpect(status().isUnauthorized());
		mvc.perform(json(post("/api/v1/encounters/" + id + "/records"), "{\"type\":\"NOTE\",\"body\":\"x\"}"))
				.andExpect(status().isUnauthorized());
		mvc.perform(post("/api/v1/encounters/" + id + "/completion")).andExpect(status().isUnauthorized());
		mvc.perform(get("/api/v1/professionals/me/encounters")).andExpect(status().isUnauthorized());
		mvc.perform(get("/api/v1/patients/me/encounters")).andExpect(status().isUnauthorized());
	}

	@Test
	void hostileInput_isRefusedWithoutEchoOrDamage() throws Exception {
		Visit v = visit();
		String nurse = v.clinic().nurse();
		for (String path : new String[] { "not-a-uuid", "1%27%20OR%20%271%27=%271", "..%2F..%2Fetc" }) {
			MockHttpServletResponse r = mvc.perform(as(get("/api/v1/encounters/" + path), nurse)).andReturn().getResponse();
			assertThat(r.getStatus()).isIn(400, 404);
			assertThat(r.getContentAsString()).doesNotContain("OR '1'").doesNotContain("etc");
		}
		for (String q : new String[] { "?status=x%27%3Bdrop%20table%20encounters.encounters%3B--", "?status=lower", "?from=junk",
				"?size=0", "?size=101", "?size=abc", "?from=9999-12-31T00:00:00Z" }) {
			int s = mvc.perform(as(get("/api/v1/professionals/me/encounters" + q), nurse)).andReturn().getResponse().getStatus();
			assertThat(s).as(q).isIn(400, 422);
		}
		mvc.perform(as(get("/api/v1/professionals/me/encounters"), nurse)).andExpect(status().isOk());
		assertThat(jdbc.queryForObject("select count(*) from encounters.encounters", Long.class)).isGreaterThanOrEqualTo(1);
	}

	@Test
	void theResponsesAreNotCached_andCarryTheSecurityHeaders() throws Exception {
		Visit v = visit();
		visitWithNote(v);
		MockHttpServletResponse r = records(v.patient(), v.encounter()).andExpect(status().isOk()).andReturn().getResponse();
		assertThat(r.getHeader("Cache-Control")).contains("no-store");
		assertThat(r.getHeader("X-Content-Type-Options")).isEqualTo("nosniff");
		assertThat(r.getContentType()).startsWith("application/json");
	}

	@Test
	void responsesCarryNoInternalIdsOrNames() throws Exception {
		Visit v = visit();
		visitWithNote(v);
		String all = body(mvc.perform(as(get("/api/v1/encounters/" + v.encounter()), v.patient())).andExpect(status().isOk()))
				+ body(records(v.patient(), v.encounter()).andExpect(status().isOk()))
				+ body(mvc.perform(as(get("/api/v1/professionals/me/encounters"), v.clinic().nurse())).andExpect(status().isOk()));
		assertThat(all).doesNotContain("Asha").doesNotContain("Mwakyusa").doesNotContain(userId(v.patient()).toString())
				.doesNotContain(userId(v.clinic().nurse()).toString()).doesNotContain("patientId").doesNotContain("professionalId")
				.doesNotContain("bodyEnc");
	}
}
