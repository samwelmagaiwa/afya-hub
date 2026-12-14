package tz.healthcare.modules.encounter;

import static org.assertj.core.api.Assertions.assertThat;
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
import org.springframework.test.web.servlet.ResultActions;

/**
 * Home-visit steps: the provider's arrival, and the appointment being in progress while the consultation lasts
 * (threat model docs/security/PHASE4D_THREAT_MODEL.md, H1 to H10).
 */
// The limiter is off so many requests from one test user reach the rules under test; AppointmentLimitsIT proves the limits.
@TestPropertySource(properties = "afya.rate-limit.enabled=false")
class HomeVisitStepsIT extends EncounterTestBase {

	private int homes = 0;

	/** A confirmed home visit with this patient that starts this many minutes from now. */
	private String confirmedHome(Clinic c, String patientSub, int startsInMinutes) throws Exception {
		String slot = homeSlot(c, 300L + 40L * homes++, "PROVIDER_SUPPLIED");
		String id = read(bookHome(patientSub, slot, "PROVIDER_SUPPLIED", HOME_ADDRESS, key()).andExpect(status().isCreated()), "$.id");
		mvc.perform(json(as(post("/api/v1/appointments/" + id + "/decision"), c.nurse()), "{\"decision\":\"ACCEPT\"}"))
				.andExpect(status().isOk());
		startsIn(id, startsInMinutes);
		return id;
	}

	private ResultActions arrival(String sub, String appointment) throws Exception {
		return mvc.perform(as(post("/api/v1/appointments/" + appointment + "/arrival"), sub));
	}

	private ResultActions outcome(String sub, String appointment, String outcome) throws Exception {
		return mvc.perform(json(as(post("/api/v1/appointments/" + appointment + "/outcome"), sub), "{\"outcome\":\"" + outcome + "\"}"));
	}

	private long history(String appointment, String to) {
		return jdbc.queryForObject("select count(*) from appointments.appointment_status_history where appointment_id = ?::uuid "
				+ "and to_status = ?", Long.class, appointment, to);
	}

	@Test
	void onlyTheAssignedProviderRecordsArrival() throws Exception {
		Clinic c = clinic();
		Clinic other = clinic();
		String patient = patient();
		String id = confirmedHome(c, patient, 10);
		String staff = memberOf(c.facility(), "STAFF");
		for (String who : new String[] { patient, newSubject(), c.owner(), staff, officer() }) {
			arrival(who, id).andExpect(status().isForbidden());
		}
		arrival(other.nurse(), id).andExpect(status().isNotFound());
		mvc.perform(post("/api/v1/appointments/" + id + "/arrival")).andExpect(status().isUnauthorized());
		assertThat(statusOf(id)).isEqualTo("CONFIRMED");
		arrival(c.nurse(), id).andExpect(status().isOk()).andExpect(jsonPath("$.status").value("CHECKED_IN"));
		assertThat(jdbc.queryForObject("select actor_kind from appointments.appointment_status_history where appointment_id = ?::uuid "
				+ "and to_status = 'CHECKED_IN'", String.class, id)).isEqualTo("PROVIDER");
		assertThat(auditCount("APPOINTMENT_PROVIDER_ARRIVED", userId(c.nurse()))).isEqualTo(1);
	}

	@Test
	void arrivalOnlyForAConfirmedHomeVisitInTheWindow() throws Exception {
		// A professional cannot hold two overlapping slots, so each case has its own clinic.
		Clinic c = clinic();
		// a visit at the facility has no arrival at a home
		String facilityVisit = confirmed(c, patient(), 10);
		arrival(c.nurse(), facilityVisit).andExpect(status().isUnprocessableContent());
		assertThat(statusOf(facilityVisit)).isEqualTo("CONFIRMED");
		// not yet confirmed
		Clinic p = clinic();
		String slot = homeSlot(p, 300L + 40L * homes++, "PROVIDER_SUPPLIED");
		String pending = read(bookHome(patient(), slot, "PROVIDER_SUPPLIED", HOME_ADDRESS, key()).andExpect(status().isCreated()), "$.id");
		startsIn(pending, 10);
		arrival(p.nurse(), pending).andExpect(status().isUnprocessableContent());
		// too early and too late
		Clinic e = clinic();
		String early = confirmedHome(e, patient(), 200);
		arrival(e.nurse(), early).andExpect(status().isUnprocessableContent());
		Clinic l = clinic();
		String late = confirmedHome(l, patient(), -200);
		arrival(l.nurse(), late).andExpect(status().isUnprocessableContent());
		assertThat(statusOf(early)).isEqualTo("CONFIRMED");
		assertThat(statusOf(late)).isEqualTo("CONFIRMED");
		// finished appointments and a second arrival
		Clinic d = clinic();
		String done = confirmedHome(d, patient(), 10);
		jdbc.update("update appointments.appointments set status = 'COMPLETED' where id = ?::uuid", done);
		arrival(d.nurse(), done).andExpect(status().isUnprocessableContent());
		Clinic o = clinic();
		String once = confirmedHome(o, patient(), 10);
		arrival(o.nurse(), once).andExpect(status().isOk());
		arrival(o.nurse(), once).andExpect(status().isUnprocessableContent());
		assertThat(history(once, "CHECKED_IN")).isEqualTo(1L);
		// a suspended professional records nothing
		Clinic s = clinic();
		String suspended = confirmedHome(s, patient(), 10);
		mvc.perform(json(as(post("/api/v1/admin/professional-verifications/" + s.professional() + "/suspension"), officer()),
				"{\"reason\":\"Complaint under investigation\"}")).andExpect(status().isOk());
		arrival(s.nurse(), suspended).andExpect(status().isForbidden());
		assertThat(statusOf(suspended)).isEqualTo("CONFIRMED");
	}

	@Test
	void racingArrivalsGiveOne() throws Exception {
		Clinic c = clinic();
		String id = confirmedHome(c, patient(), 10);
		ExecutorService pool = Executors.newFixedThreadPool(4);
		CountDownLatch go = new CountDownLatch(1);
		List<Future<Integer>> results = new ArrayList<>();
		for (int i = 0; i < 4; i++) {
			results.add(pool.submit(() -> {
				go.await();
				return arrival(c.nurse(), id).andReturn().getResponse().getStatus();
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
		assertThat(history(id, "CHECKED_IN")).isEqualTo(1L);
		assertThat(auditCount("APPOINTMENT_PROVIDER_ARRIVED", userId(c.nurse()))).isEqualTo(1);
		assertThat(jdbc.queryForObject("select count(*) from appointments.outbox where kind = 'APPOINTMENT_PROVIDER_ARRIVED' "
				+ "and appointment_id = ?::uuid", Long.class, id)).isEqualTo(1L);
	}

	@Test
	void thePatientIsToldOnce_withoutDetails() throws Exception {
		Clinic c = clinic();
		String patient = patient();
		String id = confirmedHome(c, patient, 10);
		arrival(c.nurse(), id).andExpect(status().isOk());
		relay.deliverPending();
		relay.deliverPending();
		String body = inbox(patient).andExpect(status().isOk()).andReturn().getResponse().getContentAsString();
		assertThat(body.split("APPOINTMENT_PROVIDER_ARRIVED", -1)).hasSize(2);
		assertThat(body).doesNotContain("Mikocheni").doesNotContain("gate");
		assertThat(inbox(c.nurse()).andReturn().getResponse().getContentAsString()).doesNotContain("APPOINTMENT_PROVIDER_ARRIVED");
	}

	@Test
	void aHomeVisitConsultationNeedsArrival() throws Exception {
		Clinic c = clinic();
		String id = confirmedHome(c, patient(), 5);
		start(c.nurse(), id).andExpect(status().isUnprocessableContent());
		assertThat(statusOf(id)).isEqualTo("CONFIRMED");
		assertThat(jdbc.queryForObject("select count(*) from encounters.encounters where appointment_id = ?::uuid", Long.class, id))
				.isZero();
		arrival(c.nurse(), id).andExpect(status().isOk());
		start(c.nurse(), id).andExpect(status().isCreated());
		assertThat(statusOf(id)).isEqualTo("IN_PROGRESS");
		// a visit at the facility still starts from confirmed
		Clinic f = clinic();
		start(f.nurse(), confirmed(f, patient())).andExpect(status().isCreated());
	}

	@Test
	void startingTheConsultationMarksItInProgress() throws Exception {
		Clinic c = clinic();
		String id = confirmed(c, patient());
		start(c.nurse(), id).andExpect(status().isCreated());
		assertThat(statusOf(id)).isEqualTo("IN_PROGRESS");
		assertThat(jdbc.queryForObject("select actor_kind from appointments.appointment_status_history where appointment_id = ?::uuid "
				+ "and to_status = 'IN_PROGRESS'", String.class, id)).isEqualTo("PROVIDER");
		assertThat(auditCount("APPOINTMENT_IN_PROGRESS", userId(c.nurse()))).isEqualTo(1);
		// starting again returns the same encounter and changes nothing
		start(c.nurse(), id).andExpect(status().isOk());
		assertThat(history(id, "IN_PROGRESS")).isEqualTo(1L);
	}

	@Test
	void aHalfDoneStartHeals() throws Exception {
		// The appointment moved and the encounter was not saved: the start can be repeated.
		Clinic c = clinic();
		String id = confirmed(c, patient());
		jdbc.update("update appointments.appointments set status = 'IN_PROGRESS' where id = ?::uuid", id);
		start(c.nurse(), id).andExpect(status().isCreated());
		assertThat(statusOf(id)).isEqualTo("IN_PROGRESS");
		Clinic h = clinic();
		String home = confirmedHome(h, patient(), 5);
		arrival(h.nurse(), home).andExpect(status().isOk());
		jdbc.update("update appointments.appointments set status = 'IN_PROGRESS' where id = ?::uuid", home);
		start(h.nurse(), home).andExpect(status().isCreated());
	}

	@Test
	void anAppointmentInProgressIsProtected() throws Exception {
		Clinic c = clinic();
		String patient = patient();
		String id = confirmed(c, patient);
		start(c.nurse(), id).andExpect(status().isCreated());
		mvc.perform(as(post("/api/v1/appointments/" + id + "/cancel"), patient)).andExpect(status().isUnprocessableContent());
		mvc.perform(as(post("/api/v1/appointments/" + id + "/cancel"), c.nurse())).andExpect(status().isUnprocessableContent());
		mvc.perform(as(post("/api/v1/appointments/" + id + "/reschedule-request"), c.nurse())).andExpect(status().isUnprocessableContent());
		mvc.perform(as(post("/api/v1/appointments/" + id + "/check-in"), c.nurse())).andExpect(status().isUnprocessableContent());
		outcome(c.nurse(), id, "NO_SHOW").andExpect(status().isUnprocessableContent());
		outcome(c.nurse(), id, "COMPLETED").andExpect(status().isUnprocessableContent());
		assertThat(statusOf(id)).isEqualTo("IN_PROGRESS");
		// only completing the consultation finishes the appointment
		String encounter = jdbc.queryForObject("select id::text from encounters.encounters where appointment_id = ?::uuid", String.class, id);
		write(c.nurse(), encounter, "NOTE", "Seen and treated.", key()).andExpect(status().isCreated());
		complete(c.nurse(), encounter).andExpect(status().isOk());
		assertThat(statusOf(id)).isEqualTo("COMPLETED");
	}

	@Test
	void noShowAfterAHomeArrival_butNotAtTheFacility() throws Exception {
		Clinic c = clinic();
		String home = confirmedHome(c, patient(), -10);
		arrival(c.nurse(), home).andExpect(status().isOk());
		outcome(c.nurse(), home, "NO_SHOW").andExpect(status().isOk()).andExpect(jsonPath("$.status").value("NO_SHOW"));
		// at the facility a patient who arrived was checked in and was there
		Clinic f = clinic();
		String visit = confirmed(f, patient(), -10);
		mvc.perform(as(post("/api/v1/appointments/" + visit + "/check-in"), f.nurse())).andExpect(status().isOk());
		outcome(f.nurse(), visit, "NO_SHOW").andExpect(status().isUnprocessableContent());
		assertThat(statusOf(visit)).isEqualTo("CHECKED_IN");
	}

	@Test
	void theRouteRefusesAnonymousAndMalformedInput() throws Exception {
		Clinic c = clinic();
		mvc.perform(post("/api/v1/appointments/" + UUID.randomUUID() + "/arrival")).andExpect(status().isUnauthorized());
		arrival(c.nurse(), UUID.randomUUID().toString()).andExpect(status().isNotFound());
		arrival(c.nurse(), "not-an-id").andExpect(status().isBadRequest());
	}
}
