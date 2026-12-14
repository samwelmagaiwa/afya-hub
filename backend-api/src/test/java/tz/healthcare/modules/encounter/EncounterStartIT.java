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

/** Starting a consultation (threat model E2, E7, E8). */
// The limiter is off so many requests from one test user reach the rules under test; EncounterLimitsIT proves the limits.
@TestPropertySource(properties = "afya.rate-limit.enabled=false")
class EncounterStartIT extends EncounterTestBase {

	@Test
	void theAssignedProviderStarts_andAskingAgainReturnsTheSameEncounter() throws Exception {
		Clinic c = clinic();
		String patient = patient();
		String appointment = confirmed(c, patient);
		String first = read(start(c.nurse(), appointment).andExpect(status().isCreated())
				.andExpect(jsonPath("$.status").value("IN_PROGRESS")).andExpect(jsonPath("$.appointmentId").value(appointment)), "$.id");
		String second = read(start(c.nurse(), appointment).andExpect(status().isOk()), "$.id");
		assertThat(second).isEqualTo(first);
		assertThat(jdbc.queryForObject("select count(*) from encounters.encounters where appointment_id = ?::uuid", Long.class,
				appointment)).isEqualTo(1);
		assertThat(auditRows("ENCOUNTER_STARTED", first)).isEqualTo(1);
	}

	@Test
	void onlyTheAssignedProviderStarts() throws Exception {
		Clinic c = clinic();
		Clinic other = clinic();
		String patient = patient();
		String appointment = confirmed(c, patient);
		start(other.nurse(), appointment).andExpect(status().isNotFound());
		start(patient, appointment).andExpect(status().isForbidden());
		start(c.owner(), appointment).andExpect(status().isForbidden());
		start(memberOf(c.facility(), "STAFF"), appointment).andExpect(status().isForbidden());
		start(newSubject(), appointment).andExpect(status().isForbidden());
		start(c.nurse(), UUID.randomUUID().toString()).andExpect(status().isNotFound());
		mvc.perform(post("/api/v1/appointments/" + appointment + "/encounter")).andExpect(status().isUnauthorized());
		assertThat(jdbc.queryForObject("select count(*) from encounters.encounters where appointment_id = ?::uuid", Long.class,
				appointment)).isZero();
	}

	@Test
	void onlyAConfirmedAppointmentInTheWindow() throws Exception {
		Clinic c = clinic();
		// every appointment of one professional gets its own time: a provider cannot be in two places
		String pending = booked(patient(), oneSlot(c, 300));
		startsIn(pending, 5);
		start(c.nurse(), pending).andExpect(status().isUnprocessableContent());

		String early = confirmed(c, patient(), 120); // more than 15 minutes before the start
		start(c.nurse(), early).andExpect(status().isUnprocessableContent());

		String late = confirmed(c, patient(), -400); // ended more than four hours ago
		start(c.nurse(), late).andExpect(status().isUnprocessableContent());

		String cancelled = confirmed(c, patient(), 200);
		mvc.perform(json(as(post("/api/v1/appointments/" + cancelled + "/cancel"), c.nurse()), "")).andExpect(status().isOk());
		start(c.nurse(), cancelled).andExpect(status().isUnprocessableContent());

		String justOver = confirmed(c, patient(), -60); // ended half an hour ago: still inside the window
		start(c.nurse(), justOver).andExpect(status().isCreated());

		String checkedIn = confirmed(c, patient(), 40);
		mvc.perform(as(post("/api/v1/appointments/" + checkedIn + "/check-in"), c.nurse())).andExpect(status().isOk());
		startsIn(checkedIn, -120);
		start(c.nurse(), checkedIn).andExpect(status().isCreated());
	}

	@Test
	void racingStartsGiveOneEncounter() throws Exception {
		Clinic c = clinic();
		String appointment = confirmed(c, patient());
		ExecutorService pool = Executors.newFixedThreadPool(6);
		CountDownLatch go = new CountDownLatch(1);
		List<Future<Integer>> results = new ArrayList<>();
		for (int i = 0; i < 6; i++) {
			results.add(pool.submit(() -> {
				go.await();
				return start(c.nurse(), appointment).andReturn().getResponse().getStatus();
			}));
		}
		go.countDown();
		List<Integer> codes = new ArrayList<>();
		for (Future<Integer> f : results) {
			codes.add(f.get());
		}
		pool.shutdown();
		assertThat(codes.stream().filter(s -> s == 201).count()).as(codes.toString()).isEqualTo(1);
		assertThat(codes).allMatch(s -> s == 201 || s == 200);
		assertThat(jdbc.queryForObject("select count(*) from encounters.encounters where appointment_id = ?::uuid", Long.class,
				appointment)).isEqualTo(1);
	}

	@Test
	void theEncounterShowsThePatientByPublicReferenceOnly() throws Exception {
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
		String body = body(start(c.nurse(), appointment).andExpect(status().isCreated())
				.andExpect(jsonPath("$.subject.relationship").value("CHILD")));
		assertThat(body).doesNotContain("Zawadi").doesNotContain("Mwakyusa").doesNotContain("Asha")
				.doesNotContain(userId(guardian).toString()).doesNotContain("patientId").doesNotContain("professionalId");
	}
}
