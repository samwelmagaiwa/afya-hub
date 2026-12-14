package tz.healthcare.modules.appointment;

import static org.assertj.core.api.Assertions.assertThat;
import static org.springframework.test.web.servlet.request.MockMvcRequestBuilders.get;
import static org.springframework.test.web.servlet.request.MockMvcRequestBuilders.post;
import static org.springframework.test.web.servlet.result.MockMvcResultMatchers.jsonPath;
import static org.springframework.test.web.servlet.result.MockMvcResultMatchers.status;

import java.util.Set;
import java.util.UUID;

import org.junit.jupiter.api.Test;
import org.springframework.test.context.TestPropertySource;
import org.springframework.test.web.servlet.ResultActions;

import tools.jackson.databind.JsonNode;
import tools.jackson.databind.ObjectMapper;

/** Checking a patient in at the facility, and the facility's own view (threat model C1 to C4). */
// The limiter is off so many requests from one test user reach the rules under test; AppointmentLimitsIT proves the limits.
@TestPropertySource(properties = "afya.rate-limit.enabled=false")
class CheckInIT extends AppointmentTestBase {

	private ResultActions checkIn(String sub, String appointment) throws Exception {
		return mvc.perform(as(post("/api/v1/appointments/" + appointment + "/check-in"), sub));
	}

	private ResultActions facilityList(String sub, String facility, String query) throws Exception {
		return mvc.perform(as(get("/api/v1/facilities/" + facility + "/appointments" + query), sub));
	}

	private int made = 0;

	/**
	 * A confirmed appointment that starts this many minutes from now. Each one is published well apart first, because a
	 * professional cannot hold two overlapping open slots; the caller keeps the later start times apart for the same reason.
	 */
	private String confirmed(Clinic c, int startsInMinutes) throws Exception {
		String id = booked(patient(), oneSlot(c, 300L + 40L * made++));
		mvc.perform(json(as(post("/api/v1/appointments/" + id + "/decision"), c.nurse()), "{\"decision\":\"ACCEPT\"}"))
				.andExpect(status().isOk());
		startsIn(id, startsInMinutes);
		return id;
	}

	/** Starts in half an hour: inside the check-in window. */
	private String confirmedSoon(Clinic c) throws Exception {
		return confirmed(c, 30);
	}

	@Test
	void facilityStaffCheckAPatientIn_andTheProviderIsTold() throws Exception {
		Clinic c = clinic();
		String id = confirmedSoon(c);
		String staff = memberOf(c.facility(), "STAFF");
		checkIn(staff, id).andExpect(status().isOk()).andExpect(jsonPath("$.status").value("CHECKED_IN"));
		assertThat(jdbc.queryForObject("select actor_kind from appointments.appointment_status_history where appointment_id = ?::uuid "
				+ "and to_status = 'CHECKED_IN'", String.class, id)).isEqualTo("FACILITY");
		assertThat(auditCount("APPOINTMENT_CHECKED_IN", userId(staff))).isEqualTo(1);
		relay.deliverPending();
		inbox(c.nurse()).andExpect(jsonPath("$.items[?(@.kind=='APPOINTMENT_CHECKED_IN')]").isNotEmpty());
	}

	@Test
	void anAdmin_theOwner_andTheAssignedProvider_canAlsoCheckIn() throws Exception {
		Clinic a = clinic();
		checkIn(memberOf(a.facility(), "ADMIN"), confirmedSoon(a)).andExpect(status().isOk());
		Clinic b = clinic();
		checkIn(b.owner(), confirmedSoon(b)).andExpect(status().isOk());
		Clinic c = clinic();
		String byProvider = confirmedSoon(c);
		checkIn(c.nurse(), byProvider).andExpect(status().isOk());
		assertThat(jdbc.queryForObject("select actor_kind from appointments.appointment_status_history where appointment_id = ?::uuid "
				+ "and to_status = 'CHECKED_IN'", String.class, byProvider)).isEqualTo("PROVIDER");
	}

	@Test
	void nobodyElseCanCheckIn_andTheAnswerIsNotFound() throws Exception {
		Clinic c = clinic();
		Clinic other = clinic();
		String id = confirmedSoon(c);
		for (String who : new String[] { patient(), newSubject(), other.nurse(), other.owner(), memberOf(other.facility(), "STAFF"),
				officer() }) {
			checkIn(who, id).andExpect(status().isNotFound());
		}
		mvc.perform(post("/api/v1/appointments/" + id + "/check-in")).andExpect(status().isUnauthorized());
		checkIn(memberOf(c.facility(), "STAFF"), UUID.randomUUID().toString()).andExpect(status().isNotFound());
		assertThat(statusOf(id)).isEqualTo("CONFIRMED");
	}

	@Test
	void theBookingPatientCannotCheckThemselvesIn() throws Exception {
		Clinic c = clinic();
		String patient = patient();
		String id = booked(patient, oneSlot(c, 300));
		mvc.perform(json(as(post("/api/v1/appointments/" + id + "/decision"), c.nurse()), "{\"decision\":\"ACCEPT\"}")).andExpect(status().isOk());
		startsIn(id, 30);
		checkIn(patient, id).andExpect(status().isNotFound());
		assertThat(statusOf(id)).isEqualTo("CONFIRMED");
	}

	@Test
	void onlyAConfirmedVisitAtTheFacility_insideTheWindow_canBeCheckedIn() throws Exception {
		Clinic c = clinic();
		String staff = memberOf(c.facility(), "STAFF");

		String pending = booked(patient(), oneSlot(c, 300));
		startsIn(pending, 5);
		checkIn(staff, pending).andExpect(status().isUnprocessableContent());

		String early = confirmed(c, 600);
		checkIn(staff, early).andExpect(status().isUnprocessableContent()); // hours before the start

		String over = confirmed(c, -60);
		checkIn(staff, over).andExpect(status().isUnprocessableContent()); // already ended

		String home = read(bookHome(patient(), homeSlot(c, 900, "PROVIDER_SUPPLIED"), "PROVIDER_SUPPLIED", HOME_ADDRESS, key())
				.andExpect(status().isCreated()), "$.id");
		mvc.perform(json(as(post("/api/v1/appointments/" + home + "/decision"), c.nurse()), "{\"decision\":\"ACCEPT\"}")).andExpect(status().isOk());
		startsIn(home, 40);
		checkIn(staff, home).andExpect(status().isUnprocessableContent());
	}

	@Test
	void aVisitIsCheckedInOnce_andNotWhileTheFacilityIsSuspended() throws Exception {
		Clinic c = clinic();
		String staff = memberOf(c.facility(), "STAFF");
		String once = confirmed(c, 5);
		checkIn(staff, once).andExpect(status().isOk());
		checkIn(staff, once).andExpect(status().isUnprocessableContent());

		String suspended = confirmed(c, 40);
		jdbc.update("update facilities.healthcare_facilities set status = 'SUSPENDED' where id = ?::uuid", c.facility());
		checkIn(staff, suspended).andExpect(status().isUnprocessableContent());
		jdbc.update("update facilities.healthcare_facilities set status = 'VERIFIED' where id = ?::uuid", c.facility());
		checkIn(staff, suspended).andExpect(status().isOk());
	}

	@Test
	void aRemovedMemberCannotCheckIn() throws Exception {
		Clinic c = clinic();
		String staff = memberOf(c.facility(), "STAFF");
		String id = confirmedSoon(c);
		jdbc.update("update facilities.facility_members set status = 'REMOVED' where user_id = ?", userId(staff));
		checkIn(staff, id).andExpect(status().isNotFound());
	}

	@Test
	void afterCheckIn_theProviderCompletes_butCannotCallItANoShow_andThePatientCannotCancel() throws Exception {
		Clinic c = clinic();
		String patient = patient();
		String id = booked(patient, oneSlot(c, 300));
		mvc.perform(json(as(post("/api/v1/appointments/" + id + "/decision"), c.nurse()), "{\"decision\":\"ACCEPT\"}")).andExpect(status().isOk());
		startsIn(id, -5); // started five minutes ago, still running
		checkIn(memberOf(c.facility(), "STAFF"), id).andExpect(status().isOk());
		mvc.perform(json(as(post("/api/v1/appointments/" + id + "/outcome"), c.nurse()), "{\"outcome\":\"NO_SHOW\"}"))
				.andExpect(status().isUnprocessableContent());
		mvc.perform(json(as(post("/api/v1/appointments/" + id + "/cancel"), patient), "")).andExpect(status().isUnprocessableContent());
		mvc.perform(json(as(post("/api/v1/appointments/" + id + "/outcome"), c.nurse()), "{\"outcome\":\"COMPLETED\"}"))
				.andExpect(status().isOk()).andExpect(jsonPath("$.status").value("COMPLETED"));
	}

	@Test
	void aMemberSeesOnlyTheirOwnFacility_andNonMembersLearnNothing() throws Exception {
		Clinic c = clinic();
		Clinic other = clinic();
		String mine = confirmedSoon(c);
		String theirs = confirmedSoon(other);
		String staff = memberOf(c.facility(), "STAFF");
		String list = body(facilityList(staff, c.facility(), "").andExpect(status().isOk()).andExpect(jsonPath("$.length()").value(1)));
		assertThat(list).contains(mine).doesNotContain(theirs);
		// a non-member, a member of the other facility, a patient, and a facility that does not exist all get the same answer
		for (String who : new String[] { patient(), newSubject(), memberOf(other.facility(), "STAFF"), other.nurse(), officer() }) {
			facilityList(who, c.facility(), "").andExpect(status().isNotFound());
		}
		facilityList(staff, UUID.randomUUID().toString(), "").andExpect(status().isNotFound());
		facilityList(staff, other.facility(), "").andExpect(status().isNotFound());
		mvc.perform(get("/api/v1/facilities/" + c.facility() + "/appointments")).andExpect(status().isUnauthorized());
		facilityList(staff, "not-a-uuid", "").andExpect(status().isBadRequest());
	}

	@Test
	void theFacilityViewIsMinimal() throws Exception {
		Clinic c = clinic();
		String patient = patient();
		String guardian = patient();
		String child = dependantOf(guardian);
		String slot = oneSlot(c, 300);
		mvc.perform(json(as(post("/api/v1/appointments"), guardian), "{\"slotId\":\"" + slot + "\",\"dependantId\":\"" + child + "\"}")
				.header("Idempotency-Key", key())).andExpect(status().isCreated());
		booked(patient, oneSlot(c, 420));
		String staff = memberOf(c.facility(), "STAFF");
		String json = body(facilityList(staff, c.facility(), "?from=" + in(0) + "&to=" + in(60 * 24)).andExpect(status().isOk()));
		JsonNode rows = new ObjectMapper().readTree(json);
		assertThat(rows.size()).isEqualTo(2);
		Set<String> allowed = Set.of("id", "status", "startsAt", "endsAt", "family", "mode", "providerName", "subjectPublicId");
		for (JsonNode row : rows) {
			row.propertyNames().forEach(name -> assertThat(allowed).contains(name));
		}
		assertThat(json).doesNotContain("CHILD").doesNotContain("relationship").doesNotContain("providerId")
				.doesNotContain("visitAddress").doesNotContain(userId(patient).toString()).doesNotContain("Asha");
	}

	@Test
	void theFacilityViewIsBounded() throws Exception {
		Clinic c = clinic();
		String staff = memberOf(c.facility(), "STAFF");
		for (String q : new String[] { "?size=0", "?size=101", "?status=nonsense", "?from=junk",
				"?from=" + in(0) + "&to=" + in(60 * 24 * 8), "?from=" + in(60) + "&to=" + in(0), "?from=9999-12-31T00:00:00Z" }) {
			int s = facilityList(staff, c.facility(), q).andReturn().getResponse().getStatus();
			assertThat(s).as(q).isIn(400, 422);
		}
	}
}
