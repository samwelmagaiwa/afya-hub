package tz.healthcare.modules.appointment;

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

/** Moving an appointment, asking for a new time, and cancelling late (threat model R1 to R5). */
// The limiter is off so many requests from one test user reach the rules under test; AppointmentLimitsIT proves the limits.
@TestPropertySource(properties = "afya.rate-limit.enabled=false")
class RescheduleIT extends AppointmentTestBase {

	private ResultActions reschedule(String sub, String appointment, String slot, String key) throws Exception {
		return mvc.perform(json(as(post("/api/v1/appointments/" + appointment + "/reschedule"), sub),
				"{\"slotId\":\"" + slot + "\"}").header("Idempotency-Key", key));
	}

	private ResultActions askForNewTime(String sub, String appointment) throws Exception {
		return mvc.perform(as(post("/api/v1/appointments/" + appointment + "/reschedule-request"), sub));
	}

	private void accept(Clinic c, String appointment) throws Exception {
		mvc.perform(json(as(post("/api/v1/appointments/" + appointment + "/decision"), c.nurse()), "{\"decision\":\"ACCEPT\"}"))
				.andExpect(status().isOk());
	}

	@Test
	void aPatientMovesToAnotherSlotOfTheSameProvider_inOneStep() throws Exception {
		Clinic c = clinic();
		String patient = patient();
		String first = oneSlot(c, 300);
		String second = oneSlot(c, 420);
		String old = booked(patient, first);
		accept(c, old);

		String moved = read(reschedule(patient, old, second, key()).andExpect(status().isCreated())
				.andExpect(jsonPath("$.status").value("PENDING_PROVIDER")).andExpect(jsonPath("$.rescheduledFrom").value(old)), "$.id");
		assertThat(statusOf(old)).isEqualTo("CANCELLED");
		assertThat(reasonOf(old)).isEqualTo("PATIENT_RESCHEDULE");
		assertThat(statusOf(moved)).isEqualTo("PENDING_PROVIDER"); // the provider approves the new time
		// the first slot is offered again, the second is held
		mvc.perform(as(org.springframework.test.web.servlet.request.MockMvcRequestBuilders
				.get("/api/v1/discovery/providers/" + c.professional() + "/slots"), patient()))
				.andExpect(jsonPath("$.items.length()").value(1)).andExpect(jsonPath("$.items[0].id").value(first));
		relay.deliverPending();
		inbox(c.nurse()).andExpect(jsonPath("$.items[?(@.kind=='APPOINTMENT_RESCHEDULED' && @.subjectId=='" + moved + "')]").isNotEmpty());
		assertThat(auditCount("APPOINTMENT_RESCHEDULED", userId(patient))).isEqualTo(1);
	}

	@Test
	void aFailedRescheduleChangesNothing() throws Exception {
		Clinic c = clinic();
		String patient = patient();
		String first = oneSlot(c, 300);
		String taken = oneSlot(c, 420);
		String old = booked(patient, first);
		accept(c, old);
		booked(patient(), taken);

		reschedule(patient, old, taken, key()).andExpect(status().isConflict());
		reschedule(patient, old, UUID.randomUUID().toString(), key()).andExpect(status().isNotFound());
		assertThat(statusOf(old)).isEqualTo("CONFIRMED");
		assertThat(jdbc.queryForObject("select count(*) from appointments.appointments where rescheduled_from = ?::uuid", Long.class, old))
				.isZero();
	}

	@Test
	void onlyTheSameProviderAndServiceIsAllowed() throws Exception {
		Clinic c = clinic();
		Clinic other = clinic();
		String patient = patient();
		String old = booked(patient, oneSlot(c, 300));
		reschedule(patient, old, oneSlot(other, 420), key()).andExpect(status().isUnprocessableContent());
		reschedule(patient, old, homeSlot(c, 540, "PROVIDER_SUPPLIED"), key()).andExpect(status().isUnprocessableContent());
		assertThat(statusOf(old)).isEqualTo("PENDING_PROVIDER");
	}

	@Test
	void aChainOfMovesIsLimited() throws Exception {
		Clinic c = clinic();
		String patient = patient();
		String current = booked(patient, oneSlot(c, 300));
		for (int i = 1; i <= 3; i++) {
			current = read(reschedule(patient, current, oneSlot(c, 300L + i * 120), key()).andExpect(status().isCreated()), "$.id");
		}
		reschedule(patient, current, oneSlot(c, 900), key()).andExpect(status().isUnprocessableContent());
		assertThat(statusOf(current)).isEqualTo("PENDING_PROVIDER");
	}

	@Test
	void onlyTheBookerCanReschedule_andNotOnceItHasStartedOrEnded() throws Exception {
		Clinic c = clinic();
		String patient = patient();
		String id = booked(patient, oneSlot(c, 300));
		String target = oneSlot(c, 420);
		reschedule(patient(), id, target, key()).andExpect(status().isNotFound());
		reschedule(newSubject(), id, target, key()).andExpect(status().isForbidden());
		reschedule(c.nurse(), id, target, key()).andExpect(status().isForbidden());
		startsIn(id, -10);
		reschedule(patient, id, target, key()).andExpect(status().isUnprocessableContent());
		jdbc.update("update appointments.appointments set status = 'CANCELLED', status_reason = 'PATIENT_REQUEST' where id = ?::uuid", id);
		reschedule(patient, id, target, key()).andExpect(status().isUnprocessableContent());
	}

	@Test
	void aRetryWithTheSameKeyReturnsTheSameNewAppointment_andTheKeyIsRequired() throws Exception {
		Clinic c = clinic();
		String patient = patient();
		String old = booked(patient, oneSlot(c, 300));
		String target = oneSlot(c, 420);
		String key = key();
		String first = read(reschedule(patient, old, target, key).andExpect(status().isCreated()), "$.id");
		String second = read(reschedule(patient, old, target, key).andExpect(status().isCreated()), "$.id");
		assertThat(second).isEqualTo(first);
		reschedule(patient, old, oneSlot(c, 540), key).andExpect(status().isUnprocessableContent());
		mvc.perform(json(as(post("/api/v1/appointments/" + old + "/reschedule"), patient), "{\"slotId\":\"" + target + "\"}"))
				.andExpect(status().isUnprocessableContent());
		mvc.perform(json(as(post("/api/v1/appointments/" + old + "/reschedule"), patient),
				"{\"slotId\":\"" + target + "\",\"patientId\":\"" + UUID.randomUUID() + "\"}").header("Idempotency-Key", key()))
				.andExpect(status().isBadRequest());
	}

	@Test
	void fiveRacingReschedulesOfOneAppointment_produceExactlyOneNewOne() throws Exception {
		Clinic c = clinic();
		String patient = patient();
		String old = booked(patient, oneSlot(c, 300));
		List<String> targets = new ArrayList<>();
		for (int i = 0; i < 5; i++) {
			targets.add(oneSlot(c, 420L + i * 60));
		}
		ExecutorService pool = Executors.newFixedThreadPool(5);
		CountDownLatch go = new CountDownLatch(1);
		List<Future<Integer>> results = new ArrayList<>();
		for (String target : targets) {
			results.add(pool.submit(() -> {
				go.await();
				return reschedule(patient, old, target, key()).andReturn().getResponse().getStatus();
			}));
		}
		go.countDown();
		List<Integer> codes = new ArrayList<>();
		for (Future<Integer> f : results) {
			codes.add(f.get());
		}
		pool.shutdown();
		assertThat(codes.stream().filter(s -> s == 201).count()).as(codes.toString()).isEqualTo(1);
		assertThat(codes).allMatch(s -> s == 201 || s == 409 || s == 422);
		assertThat(jdbc.queryForObject("select count(*) from appointments.appointments where rescheduled_from = ?::uuid", Long.class, old))
				.isEqualTo(1);
		assertThat(statusOf(old)).isEqualTo("CANCELLED");
	}

	@Test
	void aProviderAsksForANewTime_andThePatientMovesOrCancels() throws Exception {
		Clinic c = clinic();
		String patient = patient();
		String id = booked(patient, oneSlot(c, 300));
		accept(c, id);
		askForNewTime(c.nurse(), id).andExpect(status().isOk()).andExpect(jsonPath("$.status").value("RESCHEDULE_REQUESTED"));
		relay.deliverPending();
		inbox(patient).andExpect(jsonPath("$.items[?(@.kind=='APPOINTMENT_RESCHEDULE_REQUESTED')]").isNotEmpty());
		// the provider cannot also accept or decline it now, nor ask twice
		mvc.perform(json(as(post("/api/v1/appointments/" + id + "/decision"), c.nurse()), "{\"decision\":\"ACCEPT\"}"))
				.andExpect(status().isUnprocessableContent());
		askForNewTime(c.nurse(), id).andExpect(status().isUnprocessableContent());

		reschedule(patient, id, oneSlot(c, 420), key()).andExpect(status().isCreated());
		assertThat(statusOf(id)).isEqualTo("CANCELLED");

		String second = booked(patient, oneSlot(c, 660));
		askForNewTime(c.nurse(), second).andExpect(status().isOk());
		mvc.perform(json(as(post("/api/v1/appointments/" + second + "/cancel"), patient), "")).andExpect(status().isOk());
		assertThat(statusOf(second)).isEqualTo("CANCELLED");
	}

	@Test
	void onlyTheAssignedProviderCanAsk() throws Exception {
		Clinic c = clinic();
		Clinic other = clinic();
		String patient = patient();
		String id = booked(patient, oneSlot(c, 300));
		askForNewTime(patient, id).andExpect(status().isForbidden());
		askForNewTime(other.nurse(), id).andExpect(status().isNotFound());
		askForNewTime(newSubject(), id).andExpect(status().isForbidden());
		startsIn(id, -10);
		askForNewTime(c.nurse(), id).andExpect(status().isUnprocessableContent());
		assertThat(statusOf(id)).isEqualTo("PENDING_PROVIDER");
	}

	@Test
	void anUnansweredRescheduleRequestExpires_andFreesTheSlot() throws Exception {
		Clinic c = clinic();
		String slot = oneSlot(c, 300);
		String id = booked(patient(), slot);
		askForNewTime(c.nurse(), id).andExpect(status().isOk());
		appointmentService.expireOverdue();
		assertThat(statusOf(id)).isEqualTo("RESCHEDULE_REQUESTED"); // not yet: the patient has a day

		jdbc.update("update appointments.appointments set updated_at = now() - interval '25 hours' where id = ?::uuid", id);
		appointmentService.expireOverdue();
		assertThat(statusOf(id)).isEqualTo("EXPIRED");
		booked(patient(), slot);
	}

	@Test
	void aLateCancellationIsRecordedNotBlocked_andAProviderCancellationIsNotLate() throws Exception {
		Clinic c = clinic();
		String patient = patient();
		String late = booked(patient, oneSlot(c, 60));
		mvc.perform(json(as(post("/api/v1/appointments/" + late + "/cancel"), patient), "")).andExpect(status().isOk())
				.andExpect(jsonPath("$.statusReason").value("PATIENT_LATE_CANCEL"));
		String early = booked(patient, oneSlot(c, 400));
		mvc.perform(json(as(post("/api/v1/appointments/" + early + "/cancel"), patient), "")).andExpect(status().isOk())
				.andExpect(jsonPath("$.statusReason").value("PATIENT_REQUEST"));
		String byProvider = booked(patient, oneSlot(c, 90));
		mvc.perform(json(as(post("/api/v1/appointments/" + byProvider + "/cancel"), c.nurse()), "")).andExpect(status().isOk())
				.andExpect(jsonPath("$.statusReason").value("PROVIDER_REQUEST"));
	}
}
