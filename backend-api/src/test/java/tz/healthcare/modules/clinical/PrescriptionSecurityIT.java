package tz.healthcare.modules.clinical;

import static org.assertj.core.api.Assertions.assertThat;
import static org.springframework.test.web.servlet.request.MockMvcRequestBuilders.delete;
import static org.springframework.test.web.servlet.request.MockMvcRequestBuilders.get;
import static org.springframework.test.web.servlet.request.MockMvcRequestBuilders.post;
import static org.springframework.test.web.servlet.result.MockMvcResultMatchers.header;
import static org.springframework.test.web.servlet.result.MockMvcResultMatchers.jsonPath;
import static org.springframework.test.web.servlet.result.MockMvcResultMatchers.status;

import java.util.UUID;

import org.junit.jupiter.api.Test;
import org.springframework.test.context.TestPropertySource;

/** Who may write and read prescriptions, and what the audit holds (threat model X1 to X3, X11 to X13). */
// The limiter is off so many requests from one test user reach the rules under test.
@TestPropertySource(properties = "afya.rate-limit.enabled=false")
class PrescriptionSecurityIT extends PrescriptionTestBase {

	private String pharmacist() throws Exception {
		String sub = newSubject();
		verify(submittedProfessional(sub, "PHARMACIST"));
		return sub;
	}

	@Test
	void onlyAPrescribingProfessionWrites() throws Exception {
		Consult v = consult();
		String id = issued(v);
		String staff = memberOf(v.clinic().facility(), "STAFF");
		for (String who : new String[] { clinic().nurse(), pharmacist(), v.patient(), officer(), reviewer(), staff, v.clinic().owner(),
				newSubject() }) {
			issue(who, v.encounter(), standard()).andExpect(status().isForbidden());
			cancel(who, id, "ENTERED_IN_ERROR").andExpect(status().isForbidden());
		}
		assertThat(count(v.encounter())).isEqualTo(1L);
		prescription(v.doctor(), id).andExpect(jsonPath("$.status").value("ACTIVE"));
	}

	@Test
	void anotherDoctorCannotWriteOrCancel() throws Exception {
		Consult v = consult();
		String id = issued(v);
		Consult other = consult(); // a second doctor with their own consultation
		issue(other.doctor(), v.encounter(), standard()).andExpect(status().isNotFound());
		cancel(other.doctor(), id, "ENTERED_IN_ERROR").andExpect(status().isNotFound());
		prescriptions(other.doctor(), v.encounter()).andExpect(status().isNotFound());
		prescription(other.doctor(), id).andExpect(status().isNotFound());
		assertThat(count(v.encounter())).isEqualTo(1L);
	}

	@Test
	void aSuspendedDoctorLosesAccess() throws Exception {
		Consult v = consult();
		String id = issued(v);
		mvc.perform(json(as(post("/api/v1/admin/professional-verifications/" + v.clinic().professional() + "/suspension"), officer()),
				"{\"reason\":\"Complaint under investigation\"}")).andExpect(status().isOk());
		issue(v.doctor(), v.encounter(), standard()).andExpect(status().isForbidden());
		cancel(v.doctor(), id, "ENTERED_IN_ERROR").andExpect(status().isForbidden());
		prescriptions(v.doctor(), v.encounter()).andExpect(status().isNotFound());
		prescription(v.doctor(), id).andExpect(status().isNotFound());
		prescription(v.patient(), id).andExpect(status().isOk()); // the patient keeps their own
	}

	@Test
	void readsFollowTheCareRelationship_andAreAudited() throws Exception {
		Consult v = consult();
		String id = issued(v);
		long before = auditRows("PRESCRIPTION_READ", v.encounter());
		prescriptions(v.doctor(), v.encounter()).andExpect(status().isOk()).andExpect(jsonPath("$.items[0].items[0].medicine").value(MEDICINE));
		prescriptions(v.patient(), v.encounter()).andExpect(status().isOk()).andExpect(jsonPath("$.items.length()").value(1));
		prescription(v.patient(), id).andExpect(status().isOk()).andExpect(jsonPath("$.patientReference").isNotEmpty());
		assertThat(auditRows("PRESCRIPTION_READ", v.encounter())).isEqualTo(before + 2);
		assertThat(auditRows("PRESCRIPTION_READ", id)).isEqualTo(1L);
		// A stranger, a pharmacist (no dispensing route exists yet), staff, another patient and another doctor get 404.
		Consult other = consult();
		for (String who : new String[] { newSubject(), pharmacist(), officer(), reviewer(), memberOf(v.clinic().facility(), "STAFF"),
				v.clinic().owner(), patient(), other.doctor(), other.patient() }) {
			prescriptions(who, v.encounter()).andExpect(status().isNotFound());
			prescription(who, id).andExpect(status().isNotFound());
		}
		prescriptions(v.patient(), UUID.randomUUID().toString()).andExpect(status().isNotFound());
		// What was read is not in the audit.
		assertThat(jdbc.queryForObject("select count(*) from audit.audit_events where details like '%" + MEDICINE + "%'", Long.class)).isZero();
		// Responses are not cached and carry nosniff.
		prescriptions(v.patient(), v.encounter()).andExpect(header().string("X-Content-Type-Options", "nosniff"))
				.andExpect(header().string("Cache-Control", org.hamcrest.Matchers.containsString("no-store")));
	}

	@Test
	void thePatientListIsIsolated() throws Exception {
		Consult v = consult();
		String id = issued(v);
		mine(v.patient()).andExpect(status().isOk()).andExpect(jsonPath("$.length()").value(1)).andExpect(jsonPath("$[0].id").value(id));
		mine(patient()).andExpect(jsonPath("$.length()").value(0));
		mine(newSubject()).andExpect(status().isForbidden());
		mine(v.doctor()).andExpect(status().isForbidden());
		// A guardian sees a dependant's prescription only while their authority is in force.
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
		String rx = read(issue(c.nurse(), encounter, standard()).andExpect(status().isCreated()), "$.id");
		mine(guardian).andExpect(jsonPath("$.length()").value(1)).andExpect(jsonPath("$[0].id").value(rx));
		prescription(guardian, rx).andExpect(status().isOk());
		mvc.perform(as(delete("/api/v1/patients/me/dependants/" + child), guardian)).andExpect(status().isOk());
		mine(guardian).andExpect(jsonPath("$.length()").value(0));
		prescription(guardian, rx).andExpect(status().isNotFound());
		prescriptions(guardian, encounter).andExpect(status().isNotFound());
	}

	@Test
	void everyRouteRefusesAnonymousCallers() throws Exception {
		String id = UUID.randomUUID().toString();
		mvc.perform(post("/api/v1/encounters/" + id + "/prescriptions").contentType("application/json").content("{}"))
				.andExpect(status().isUnauthorized());
		mvc.perform(get("/api/v1/encounters/" + id + "/prescriptions")).andExpect(status().isUnauthorized());
		mvc.perform(get("/api/v1/prescriptions/" + id)).andExpect(status().isUnauthorized());
		mvc.perform(post("/api/v1/prescriptions/" + id + "/cancellation").contentType("application/json").content("{}"))
				.andExpect(status().isUnauthorized());
		mvc.perform(get("/api/v1/patients/me/prescriptions")).andExpect(status().isUnauthorized());
	}
}
