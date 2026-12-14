package tz.healthcare.modules.appointment;

import static org.assertj.core.api.Assertions.assertThat;
import static org.springframework.test.web.servlet.request.MockMvcRequestBuilders.get;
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

/** Booking a slot (threat model S6, S8, S10, S11, S13, S16, S17). */
// The limiter is off so many requests from one test user reach the rules under test; AppointmentLimitsIT proves the limits.
@TestPropertySource(properties = "afya.rate-limit.enabled=false")
class BookingIT extends AppointmentTestBase {

	@Test
	void aPatient_booksASlot_andBothSidesSeeItAsPending() throws Exception {
		Clinic c = clinic();
		String slot = oneSlot(c, 120);
		String patient = patient();
		String key = key();
		ResultActions made = book(patient, slot, key).andExpect(status().isCreated())
				.andExpect(jsonPath("$.status").value("PENDING_PROVIDER")).andExpect(jsonPath("$.family").value("NURSING"))
				.andExpect(jsonPath("$.providerName").value("Neema Kimaro")).andExpect(jsonPath("$.facilityId").value(c.facility()))
				.andExpect(jsonPath("$.subject.publicId").exists()).andExpect(jsonPath("$.subject.relationship").doesNotExist());
		String id = read(made, "$.id");

		mvc.perform(as(get("/api/v1/appointments/" + id), patient)).andExpect(status().isOk());
		mvc.perform(as(get("/api/v1/appointments"), patient)).andExpect(jsonPath("$.length()").value(1));
		mvc.perform(as(get("/api/v1/professionals/me/appointments"), c.nurse())).andExpect(status().isOk())
				.andExpect(jsonPath("$.length()").value(1)).andExpect(jsonPath("$[0].id").value(id));
		// the slot is no longer on offer
		mvc.perform(as(get("/api/v1/discovery/providers/" + c.professional() + "/slots"), patient))
				.andExpect(jsonPath("$.items.length()").value(0));
		assertThat(auditCount("APPOINTMENT_BOOKED", userId(patient))).isEqualTo(1);
		assertThat(jdbc.queryForObject("select count(*) from appointments.appointment_status_history where appointment_id = ?::uuid",
				Long.class, id)).isEqualTo(1);
	}

	@Test
	void responsesCarryNoInternalIds_andNoNameOfThePatient() throws Exception {
		Clinic c = clinic();
		String patient = patient();
		String id = booked(patient, oneSlot(c, 120));
		String body = body(mvc.perform(as(get("/api/v1/appointments/" + id), c.nurse())).andExpect(status().isOk()));
		String list = body(mvc.perform(as(get("/api/v1/professionals/me/appointments"), c.nurse())));
		for (String text : new String[] { body, list }) {
			assertThat(text).doesNotContain(userId(patient).toString()).doesNotContain(userId(c.nurse()).toString())
					.doesNotContain("patientId").doesNotContain("subjectId").doesNotContain("userId")
					.doesNotContain("Asha").doesNotContain("Mwakyusa");
		}
	}

	@Test
	void aRetryWithTheSameKey_returnsTheFirstAppointment_andAnythingElseWithThatKeyIsRefused() throws Exception {
		Clinic c = clinic();
		String slot = oneSlot(c, 120);
		String other = oneSlot(c, 180);
		String patient = patient();
		String key = key();
		String first = read(book(patient, slot, key).andExpect(status().isCreated()), "$.id");
		String second = read(book(patient, slot, key).andExpect(status().isCreated()), "$.id");
		assertThat(second).isEqualTo(first);
		assertThat(jdbc.queryForObject("select count(*) from appointments.appointments where slot_id = ?::uuid", Long.class, slot))
				.isEqualTo(1);
		book(patient, other, key).andExpect(status().isUnprocessableContent()); // same key, different request
		// the key belongs to the caller: someone else with the same key books on their own account
		String stranger = patient();
		book(stranger, other, key).andExpect(status().isCreated());
	}

	@Test
	void theKeyIsRequired_andMustBeWellFormed() throws Exception {
		Clinic c = clinic();
		String slot = oneSlot(c, 120);
		String patient = patient();
		mvc.perform(json(as(post("/api/v1/appointments"), patient), "{\"slotId\":\"" + slot + "\"}"))
				.andExpect(status().isUnprocessableContent());
		for (String bad : new String[] { "short", "has space in it!", "x".repeat(65), "<script>alert(1)</script>" }) {
			int s = book(patient, slot, bad).andReturn().getResponse().getStatus();
			assertThat(s).as(bad).isIn(400, 422);
		}
	}

	@Test
	void twentyPatientsRaceForOneSlot_andExactlyOneWins() throws Exception {
		Clinic c = clinic();
		String slot = oneSlot(c, 120);
		int racers = 20;
		List<String> patients = new ArrayList<>();
		for (int i = 0; i < racers; i++) {
			patients.add(patient());
		}
		ExecutorService pool = Executors.newFixedThreadPool(racers);
		CountDownLatch ready = new CountDownLatch(racers);
		CountDownLatch go = new CountDownLatch(1);
		List<Future<Integer>> results = new ArrayList<>();
		for (String p : patients) {
			results.add(pool.submit(() -> {
				ready.countDown();
				go.await();
				return book(p, slot, key()).andReturn().getResponse().getStatus();
			}));
		}
		ready.await();
		go.countDown();
		List<Integer> codes = new ArrayList<>();
		for (Future<Integer> f : results) {
			codes.add(f.get());
		}
		pool.shutdown();
		assertThat(codes.stream().filter(s -> s == 201).count()).as(codes.toString()).isEqualTo(1);
		assertThat(codes).allMatch(s -> s == 201 || s == 409);
		assertThat(jdbc.queryForObject("select count(*) from appointments.appointments where slot_id = ?::uuid and status not in ('CANCELLED','EXPIRED')",
				Long.class, slot)).isEqualTo(1);
	}

	@Test
	void aBookingAndAWithdrawalOfTheSameSlot_neverBothSucceed() throws Exception {
		for (int round = 0; round < 5; round++) {
			Clinic c = clinic();
			String slot = oneSlot(c, 120);
			String patient = patient();
			ExecutorService pool = Executors.newFixedThreadPool(2);
			CountDownLatch go = new CountDownLatch(1);
			Future<Integer> booking = pool.submit(() -> {
				go.await();
				return book(patient, slot, key()).andReturn().getResponse().getStatus();
			});
			Future<Integer> withdrawal = pool.submit(() -> {
				go.await();
				return mvc.perform(as(org.springframework.test.web.servlet.request.MockMvcRequestBuilders
						.delete("/api/v1/professionals/me/availability/" + slot), c.nurse())).andReturn().getResponse().getStatus();
			});
			go.countDown();
			int booked = booking.get();
			int withdrawn = withdrawal.get();
			pool.shutdown();
			boolean bothWon = booked == 201 && withdrawn == 204;
			long live = jdbc.queryForObject("select count(*) from appointments.appointments a join appointments.slots s on s.id = a.slot_id "
					+ "where s.id = ?::uuid and s.status = 'WITHDRAWN' and a.status not in ('CANCELLED','EXPIRED')", Long.class, slot);
			assertThat(live).as("a withdrawn slot must hold no live booking").isZero();
			assertThat(bothWon && live > 0).isFalse();
			assertThat(withdrawn).isIn(204, 409);
			assertThat(booked).isIn(201, 404, 409);
		}
	}

	@Test
	void aSlotThatIsNoLongerOffered_isMissing_notAnError() throws Exception {
		Clinic c = clinic();
		String patient = patient();
		book(patient, UUID.randomUUID().toString(), key()).andExpect(status().isNotFound());

		String past = oneSlot(c, 120);
		jdbc.update("update appointments.slots set starts_at = now() - interval '2 hours', ends_at = now() - interval '90 minutes' where id = ?::uuid", past);
		book(patient, past, key()).andExpect(status().isNotFound());

		String soon = oneSlot(c, 180);
		jdbc.update("update appointments.slots set starts_at = now() + interval '5 minutes', ends_at = now() + interval '35 minutes' where id = ?::uuid", soon);
		book(patient, soon, key()).andExpect(status().isNotFound()); // inside the minimum lead time

		String suspendedFacility = oneSlot(c, 240);
		jdbc.update("update facilities.healthcare_facilities set status = 'SUSPENDED' where id = ?::uuid", c.facility());
		book(patient, suspendedFacility, key()).andExpect(status().isNotFound());
		jdbc.update("update facilities.healthcare_facilities set status = 'VERIFIED' where id = ?::uuid", c.facility());

		jdbc.update("update facilities.facility_affiliations set status = 'ENDED' where professional_id = ?::uuid", c.professional());
		book(patient, suspendedFacility, key()).andExpect(status().isNotFound());
		jdbc.update("update facilities.facility_affiliations set status = 'APPROVED' where professional_id = ?::uuid", c.professional());

		jdbc.update("update professionals.professional_profiles set profile_status = 'SUSPENDED' where id = ?::uuid", c.professional());
		book(patient, suspendedFacility, key()).andExpect(status().isNotFound());
		jdbc.update("update professionals.professional_profiles set profile_status = 'VERIFIED' where id = ?::uuid", c.professional());
		book(patient, suspendedFacility, key()).andExpect(status().isCreated());
	}

	@Test
	void aPatientCannotHoard_morePendingAppointmentsThanTheLimit_orHoldTwoAtOnce() throws Exception {
		Clinic c = clinic();
		String patient = patient();
		// six separate non-overlapping slots; the fifth booking is the last one allowed
		List<String> slots = new ArrayList<>();
		for (int i = 0; i < 6; i++) {
			slots.add(oneSlot(c, 120L + i * 60));
		}
		for (int i = 0; i < 5; i++) {
			book(patient, slots.get(i), key()).andExpect(status().isCreated());
		}
		book(patient, slots.get(5), key()).andExpect(status().isUnprocessableContent());

		// the same hour with another professional: refused by the database, whatever the application thinks
		Clinic other = clinic();
		String patient2 = patient();
		String a = oneSlot(c, 600);
		String b = oneSlot(other, 600);
		book(patient2, a, key()).andExpect(status().isCreated());
		book(patient2, b, key()).andExpect(status().isConflict());
	}

	@Test
	void aGuardianBooksForADependant_andNobodyElseCan() throws Exception {
		Clinic c = clinic();
		String guardian = patient();
		String child = dependantOf(guardian);
		String slot = oneSlot(c, 120);
		String stranger = patient();
		mvc.perform(json(as(post("/api/v1/appointments"), stranger), "{\"slotId\":\"" + slot + "\",\"dependantId\":\"" + child + "\"}")
				.header("Idempotency-Key", key())).andExpect(status().isNotFound());
		mvc.perform(json(as(post("/api/v1/appointments"), guardian), "{\"slotId\":\"" + slot + "\",\"dependantId\":\"" + child + "\"}")
				.header("Idempotency-Key", key())).andExpect(status().isCreated())
				.andExpect(jsonPath("$.subject.relationship").value("CHILD")).andExpect(jsonPath("$.subject.publicId").exists());
		mvc.perform(json(as(post("/api/v1/appointments"), guardian), "{\"slotId\":\"" + oneSlot(c, 180) + "\",\"dependantId\":\""
				+ UUID.randomUUID() + "\"}").header("Idempotency-Key", key())).andExpect(status().isNotFound());
	}

	@Test
	void onlyAPatientBooks_andNothingTheClientSendsChoosesWhoOrWhat() throws Exception {
		Clinic c = clinic();
		String slot = oneSlot(c, 120);
		book(newSubject(), slot, key()).andExpect(status().isForbidden()); // signed in, no patient profile
		book(c.nurse(), slot, key()).andExpect(status().isForbidden());    // a professional is not a patient
		mvc.perform(json(post("/api/v1/appointments"), "{\"slotId\":\"" + slot + "\"}").header("Idempotency-Key", key()))
				.andExpect(status().isUnauthorized());
		String patient = patient();
		for (String extra : new String[] { "\"status\":\"CONFIRMED\"", "\"patientId\":\"" + UUID.randomUUID() + "\"",
				"\"professionalId\":\"" + c.professional() + "\"", "\"startsAt\":\"2030-01-01T00:00:00Z\"" }) {
			mvc.perform(json(as(post("/api/v1/appointments"), patient), "{\"slotId\":\"" + slot + "\"," + extra + "}")
					.header("Idempotency-Key", key())).andExpect(status().isBadRequest());
		}
		for (String body : new String[] { "{}", "{\"slotId\":null}", "{\"slotId\":\"not-a-uuid\"}", "[]", "null", "" }) {
			mvc.perform(json(as(post("/api/v1/appointments"), patient), body).header("Idempotency-Key", key()))
					.andExpect(status().isBadRequest());
		}
	}

	@Test
	void aStranger_andAnotherProvider_cannotSeeAnAppointment() throws Exception {
		Clinic c = clinic();
		String patient = patient();
		String id = booked(patient, oneSlot(c, 120));
		Clinic other = clinic();
		for (String who : new String[] { patient(), other.nurse(), newSubject(), other.owner(), c.owner() }) {
			mvc.perform(as(get("/api/v1/appointments/" + id), who)).andExpect(status().isNotFound());
		}
		mvc.perform(as(get("/api/v1/appointments/" + UUID.randomUUID()), patient)).andExpect(status().isNotFound());
		mvc.perform(as(get("/api/v1/professionals/me/appointments"), other.nurse())).andExpect(jsonPath("$.length()").value(0));
		mvc.perform(get("/api/v1/appointments/" + id)).andExpect(status().isUnauthorized());
	}
}
