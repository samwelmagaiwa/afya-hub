package tz.healthcare.modules.appointment;

import static org.assertj.core.api.Assertions.assertThat;
import static org.springframework.test.web.servlet.request.MockMvcRequestBuilders.delete;
import static org.springframework.test.web.servlet.request.MockMvcRequestBuilders.get;
import static org.springframework.test.web.servlet.request.MockMvcRequestBuilders.post;
import static org.springframework.test.web.servlet.result.MockMvcResultMatchers.status;

import java.util.List;
import java.util.UUID;

import org.junit.jupiter.api.Test;
import org.springframework.mock.web.MockHttpServletResponse;
import org.springframework.test.context.TestPropertySource;

/** Hostile input and missing credentials on every appointment route (threat model S1 to S3, S14, S19, S20). */
// The limiter is off so the many probes from one user reach the rules under test; AppointmentLimitsIT proves the limits.
@TestPropertySource(properties = "afya.rate-limit.enabled=false")
class AppointmentSecurityIT extends AppointmentTestBase {

	private static final List<String> PAYLOADS = List.of("' OR '1'='1", "1; DROP TABLE appointments.appointments;--",
			"<script>alert(1)</script>", "../../etc/passwd", "%00", "${jndi:ldap://x/a}", "{{7*7}}");

	@Test
	void everyRoute_refusesACallerWhoIsNotSignedIn() throws Exception {
		String id = UUID.randomUUID().toString();
		mvc.perform(get("/api/v1/professionals/me/availability")).andExpect(status().isUnauthorized());
		mvc.perform(json(post("/api/v1/professionals/me/availability"), "{}")).andExpect(status().isUnauthorized());
		mvc.perform(delete("/api/v1/professionals/me/availability/" + id)).andExpect(status().isUnauthorized());
		mvc.perform(get("/api/v1/professionals/me/appointments")).andExpect(status().isUnauthorized());
		mvc.perform(get("/api/v1/discovery/providers/" + id + "/slots")).andExpect(status().isUnauthorized());
		mvc.perform(get("/api/v1/appointments")).andExpect(status().isUnauthorized());
		mvc.perform(json(post("/api/v1/appointments"), "{}")).andExpect(status().isUnauthorized());
		mvc.perform(get("/api/v1/appointments/" + id)).andExpect(status().isUnauthorized());
		mvc.perform(post("/api/v1/appointments/" + id + "/cancel")).andExpect(status().isUnauthorized());
		mvc.perform(json(post("/api/v1/appointments/" + id + "/decision"), "{\"decision\":\"ACCEPT\"}")).andExpect(status().isUnauthorized());
		mvc.perform(json(post("/api/v1/appointments/" + id + "/outcome"), "{\"outcome\":\"COMPLETED\"}")).andExpect(status().isUnauthorized());
	}

	@Test
	void aStaffRole_givesNoAccessToAppointments() throws Exception {
		// Appointments are for patients and professionals, not platform staff: a staff role gives no access to them.
		Clinic c = clinic();
		String id = booked(patient(), oneSlot(c, 120));
		String officer = officer();
		mvc.perform(as(get("/api/v1/appointments/" + id), officer)).andExpect(status().isNotFound());
		mvc.perform(json(as(post("/api/v1/appointments/" + id + "/decision"), officer), "{\"decision\":\"ACCEPT\"}"))
				.andExpect(status().isForbidden());
		mvc.perform(as(get("/api/v1/professionals/me/appointments"), officer)).andExpect(status().isForbidden());
	}

	@Test
	void hostileText_inEveryInputPosition_isRefusedOrHarmless_andNeverEchoedBack() throws Exception {
		Clinic c = clinic();
		String patient = patient();
		String id = booked(patient, oneSlot(c, 120));
		long appointmentsBefore = jdbc.queryForObject("select count(*) from appointments.appointments", Long.class);
		for (String bad : PAYLOADS) {
			List<MockHttpServletResponse> responses = List.of(
					mvc.perform(as(get("/api/v1/appointments").param("status", bad), patient)).andReturn().getResponse(),
					mvc.perform(as(get("/api/v1/appointments").param("from", bad), patient)).andReturn().getResponse(),
					mvc.perform(as(get("/api/v1/professionals/me/appointments").param("status", bad), c.nurse())).andReturn().getResponse(),
					mvc.perform(as(get("/api/v1/discovery/providers/" + c.professional() + "/slots").param("mode", bad), patient))
							.andReturn().getResponse(),
					mvc.perform(as(get("/api/v1/discovery/providers/" + c.professional() + "/slots").param("facilityId", bad), patient))
							.andReturn().getResponse(),
					mvc.perform(json(as(post("/api/v1/appointments"), patient), "{\"slotId\":\"" + bad.replace("\"", "") + "\"}")
							.header("Idempotency-Key", key())).andReturn().getResponse(),
					mvc.perform(json(as(post("/api/v1/appointments"), patient), "{\"slotId\":\"" + UUID.randomUUID() + "\"}")
							.header("Idempotency-Key", bad)).andReturn().getResponse(),
					mvc.perform(json(as(post("/api/v1/appointments/" + id + "/decision"), c.nurse()), "{\"decision\":\"" + bad.replace("\"", "") + "\"}"))
							.andReturn().getResponse(),
					mvc.perform(json(as(post("/api/v1/professionals/me/availability"), c.nurse()),
							publishBody(bad.replace("\"", ""), "NURSING", "FACILITY", in(120), in(150), 30))).andReturn().getResponse());
			for (MockHttpServletResponse r : responses) {
				assertThat(r.getStatus()).as(bad).isBetween(400, 499);
				String text = r.getContentAsString();
				assertThat(text).as("response to " + bad).doesNotContain("<script>").doesNotContain("DROP TABLE")
						.doesNotContain("passwd").doesNotContain("jndi").doesNotContain("Exception")
						.doesNotContain("org.springframework").doesNotContain("SQL").doesNotContain("at tz.healthcare");
			}
		}
		// the tables are intact and nothing new was written
		assertThat(jdbc.queryForObject("select count(*) from appointments.appointments", Long.class)).isEqualTo(appointmentsBefore);
	}

	@Test
	void anIdentifierInThePath_thatIsNotAUuid_isABadRequest_notAServerError() throws Exception {
		String patient = patient();
		for (String bad : new String[] { "1", "abc", "%27%20OR%201=1", "..%2F..", "00000000-0000-0000-0000-00000000000g" }) {
			mvc.perform(as(get("/api/v1/appointments/" + bad), patient)).andExpect(status().isBadRequest());
			mvc.perform(as(delete("/api/v1/professionals/me/availability/" + bad), patient)).andExpect(status().isBadRequest());
		}
	}

	@Test
	void theResponses_areNotCached_andCarryTheSecurityHeaders() throws Exception {
		Clinic c = clinic();
		String patient = patient();
		String id = booked(patient, oneSlot(c, 120));
		MockHttpServletResponse r = mvc.perform(as(get("/api/v1/appointments/" + id), patient)).andExpect(status().isOk())
				.andReturn().getResponse();
		assertThat(r.getHeader("Cache-Control")).contains("no-store");
		assertThat(r.getHeader("X-Content-Type-Options")).isEqualTo("nosniff");
		assertThat(r.getContentType()).startsWith("application/json");
	}

	@Test
	void aPatientAndAProfessional_seeOnlyTheirOwnLists_neverEachOthers() throws Exception {
		Clinic a = clinic();
		Clinic b = clinic();
		String p1 = patient();
		String p2 = patient();
		booked(p1, oneSlot(a, 120));
		booked(p2, oneSlot(b, 120));
		var one = body(mvc.perform(as(get("/api/v1/appointments"), p1)).andExpect(status().isOk()));
		var two = body(mvc.perform(as(get("/api/v1/appointments"), p2)).andExpect(status().isOk()));
		assertThat(one).contains(a.facility()).doesNotContain(b.facility());
		assertThat(two).contains(b.facility()).doesNotContain(a.facility());
		assertThat(body(mvc.perform(as(get("/api/v1/professionals/me/appointments"), a.nurse()))))
				.contains(a.facility()).doesNotContain(b.facility());
		// a professional's list does not include appointments they made as a patient, and a patient list is not a provider list
		mvc.perform(as(get("/api/v1/professionals/me/appointments"), p1)).andExpect(status().isForbidden());
	}
}
