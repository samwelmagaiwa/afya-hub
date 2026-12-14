package tz.healthcare.modules.appointment;

import static org.assertj.core.api.Assertions.assertThat;
import static org.springframework.test.web.servlet.request.MockMvcRequestBuilders.get;
import static org.springframework.test.web.servlet.request.MockMvcRequestBuilders.post;
import static org.springframework.test.web.servlet.result.MockMvcResultMatchers.jsonPath;
import static org.springframework.test.web.servlet.result.MockMvcResultMatchers.status;

import org.junit.jupiter.api.Test;
import org.springframework.test.context.TestPropertySource;

/** Home visits: who supplies the equipment, and where to come (threat model H1 to H4). */
// The limiter is off so many requests from one test user reach the rules under test; AppointmentLimitsIT proves the limits.
@TestPropertySource(properties = "afya.rate-limit.enabled=false")
class HomeVisitIT extends AppointmentTestBase {

	private String publishBody(Clinic c, String mode, String equipment, long startMinutes) {
		return "{\"facilityId\":\"" + c.facility() + "\",\"family\":\"NURSING\",\"mode\":\"" + mode + "\""
				+ (equipment == null ? "" : ",\"equipmentModel\":\"" + equipment + "\"") + ",\"startsAt\":\"" + in(startMinutes)
				+ "\",\"endsAt\":\"" + in(startMinutes + 30) + "\",\"slotMinutes\":30}";
	}

	@Test
	void aHomeVisitSlotMustSayWhoSuppliesTheEquipment_andOtherSlotsMustNot() throws Exception {
		Clinic c = clinic();
		for (String bad : new String[] { null, "SOMEONE", "provider_supplied", "<b>x</b>" }) {
			mvc.perform(json(as(post("/api/v1/professionals/me/availability"), c.nurse()), publishBody(c, "HOME_VISIT", bad, 300)))
					.andExpect(status().is(bad != null && bad.startsWith("<") || "provider_supplied".equals(bad) ? 400 : 422));
		}
		mvc.perform(json(as(post("/api/v1/professionals/me/availability"), c.nurse()), publishBody(c, "FACILITY", "PROVIDER_SUPPLIED", 300)))
				.andExpect(status().isUnprocessableContent());
		mvc.perform(json(as(post("/api/v1/professionals/me/availability"), c.nurse()), publishBody(c, "HOME_VISIT", "PATIENT_SUPPLIED", 300)))
				.andExpect(status().isCreated()).andExpect(jsonPath("$[0].equipmentModel").value("PATIENT_SUPPLIED"));
		mvc.perform(json(as(post("/api/v1/professionals/me/availability"), c.nurse()), publishBody(c, "FACILITY", null, 420)))
				.andExpect(status().isCreated()).andExpect(jsonPath("$[0].equipmentModel").doesNotExist());
	}

	@Test
	void thePatientSeesTheArrangementBeforeBooking() throws Exception {
		Clinic c = clinic();
		String slot = homeSlot(c, 300, "FACILITY_SUPPLIED");
		mvc.perform(as(get("/api/v1/discovery/providers/" + c.professional() + "/slots"), patient()))
				.andExpect(status().isOk()).andExpect(jsonPath("$.items[?(@.id=='" + slot + "')].equipmentModel").value("FACILITY_SUPPLIED"));
	}

	@Test
	void aHomeVisitNeedsTheMatchingAcknowledgement_andAnAddress() throws Exception {
		Clinic c = clinic();
		String slot = homeSlot(c, 300, "PATIENT_SUPPLIED");
		String patient = patient();
		bookHome(patient, slot, null, HOME_ADDRESS, key()).andExpect(status().isUnprocessableContent());
		bookHome(patient, slot, "PROVIDER_SUPPLIED", HOME_ADDRESS, key()).andExpect(status().isUnprocessableContent()); // not what was shown
		bookHome(patient, slot, "PATIENT_SUPPLIED", null, key()).andExpect(status().isUnprocessableContent());
		bookHome(patient, slot, "PATIENT_SUPPLIED", "short", key()).andExpect(status().isUnprocessableContent());
		bookHome(patient, slot, "PATIENT_SUPPLIED", "x".repeat(201), key()).andExpect(status().isUnprocessableContent());
		bookHome(patient, slot, "PATIENT_SUPPLIED", "x".repeat(401), key()).andExpect(status().isBadRequest());
		assertThat(jdbc.queryForObject("select count(*) from appointments.appointments where slot_id = ?::uuid", Long.class, slot)).isZero();

		bookHome(patient, slot, "PATIENT_SUPPLIED", HOME_ADDRESS, key()).andExpect(status().isCreated())
				.andExpect(jsonPath("$.equipmentModel").value("PATIENT_SUPPLIED")).andExpect(jsonPath("$.visitAddress").value(HOME_ADDRESS));
	}

	@Test
	void anAcknowledgementOrAddressIsRefusedForAVisitAtTheFacility() throws Exception {
		Clinic c = clinic();
		String patient = patient();
		String slot = oneSlot(c, 300);
		bookHome(patient, slot, "PROVIDER_SUPPLIED", null, key()).andExpect(status().isUnprocessableContent());
		bookHome(patient, slot, null, HOME_ADDRESS, key()).andExpect(status().isUnprocessableContent());
		bookHome(patient, slot, null, null, key()).andExpect(status().isCreated()).andExpect(jsonPath("$.visitAddress").doesNotExist());
	}

	@Test
	void theAddressIsEncryptedAtRest_andOnlyThePartiesSeeIt() throws Exception {
		Clinic c = clinic();
		String patient = patient();
		String id = read(bookHome(patient, homeSlot(c, 300, "PROVIDER_SUPPLIED"), "PROVIDER_SUPPLIED", HOME_ADDRESS, key())
				.andExpect(status().isCreated()), "$.id");
		String stored = jdbc.queryForObject("select visit_address_enc from appointments.appointments where id = ?::uuid", String.class, id);
		assertThat(stored).isNotBlank().doesNotContain("Mikocheni").doesNotContain("Plot 12");

		mvc.perform(as(get("/api/v1/appointments/" + id), c.nurse())).andExpect(jsonPath("$.visitAddress").value(HOME_ADDRESS));
		mvc.perform(as(get("/api/v1/appointments/" + id), patient)).andExpect(jsonPath("$.visitAddress").value(HOME_ADDRESS));
		mvc.perform(as(get("/api/v1/appointments/" + id), patient())).andExpect(status().isNotFound());
		// not in the facility's staff view, not in notifications, not in audit details
		String staff = memberOf(c.facility(), "STAFF");
		assertThat(body(mvc.perform(as(get("/api/v1/facilities/" + c.facility() + "/appointments?from=" + in(0) + "&to=" + in(1440)), staff))
				.andExpect(status().isOk()))).doesNotContain("Mikocheni");
		relay.deliverPending();
		assertThat(body(inbox(c.nurse()))).doesNotContain("Mikocheni");
		assertThat(jdbc.queryForObject("select count(*) from audit.audit_events where details::text like '%Mikocheni%'", Long.class)).isZero();
	}

	@Test
	void aCiphertextCopiedToAnotherAppointmentIsNotReadable() throws Exception {
		Clinic c = clinic();
		String a = read(bookHome(patient(), homeSlot(c, 300, "PROVIDER_SUPPLIED"), "PROVIDER_SUPPLIED", HOME_ADDRESS, key())
				.andExpect(status().isCreated()), "$.id");
		String patientB = patient();
		String b = read(bookHome(patientB, homeSlot(c, 420, "PROVIDER_SUPPLIED"), "PROVIDER_SUPPLIED", HOME_ADDRESS + " B", key())
				.andExpect(status().isCreated()), "$.id");
		jdbc.update("update appointments.appointments set visit_address_enc = (select visit_address_enc from appointments.appointments where id = ?::uuid) "
				+ "where id = ?::uuid", a, b);
		int s = mvc.perform(as(get("/api/v1/appointments/" + b), patientB)).andReturn().getResponse().getStatus();
		assertThat(s).isGreaterThanOrEqualTo(400); // fails closed rather than showing another person's address
	}

	@Test
	void hostileTextInTheAddressIsRefused() throws Exception {
		Clinic c = clinic();
		String patient = patient();
		String slot = homeSlot(c, 300, "PROVIDER_SUPPLIED");
		for (String hostile : new String[] { "<script>alert(1)</script> at the gate", "Plot 12 <img src=x onerror=alert(1)>",
				"Plot 12\\u0000 Mikocheni street", "'; drop table appointments.appointments; -- Mikocheni" }) {
			int s = bookHome(patient, slot, "PROVIDER_SUPPLIED", hostile, key()).andReturn().getResponse().getStatus();
			if (hostile.startsWith("'")) {
				// plain punctuation is allowed as text: it is only ever bound as a parameter, never joined into SQL
				assertThat(s).isIn(201, 422);
			}
			else {
				assertThat(s).as(hostile).isIn(400, 422);
			}
		}
		assertThat(jdbc.queryForObject("select count(*) from appointments.appointments", Long.class)).isNotNegative();
	}

	@Test
	void theAddressIsErasedWhenTheAppointmentEnds() throws Exception {
		Clinic c = clinic();
		String patient = patient();
		String cancelled = read(bookHome(patient, homeSlot(c, 300, "PROVIDER_SUPPLIED"), "PROVIDER_SUPPLIED", HOME_ADDRESS, key())
				.andExpect(status().isCreated()), "$.id");
		mvc.perform(json(as(post("/api/v1/appointments/" + cancelled + "/cancel"), patient), "")).andExpect(status().isOk())
				.andExpect(jsonPath("$.visitAddress").doesNotExist());
		assertThat(jdbc.queryForObject("select visit_address_enc from appointments.appointments where id = ?::uuid", String.class, cancelled)).isNull();

		String done = read(bookHome(patient, homeSlot(c, 420, "PROVIDER_SUPPLIED"), "PROVIDER_SUPPLIED", HOME_ADDRESS, key())
				.andExpect(status().isCreated()), "$.id");
		mvc.perform(json(as(post("/api/v1/appointments/" + done + "/decision"), c.nurse()), "{\"decision\":\"ACCEPT\"}")).andExpect(status().isOk());
		startsIn(done, -10);
		mvc.perform(json(as(post("/api/v1/appointments/" + done + "/outcome"), c.nurse()), "{\"outcome\":\"COMPLETED\"}")).andExpect(status().isOk());
		assertThat(jdbc.queryForObject("select visit_address_enc from appointments.appointments where id = ?::uuid", String.class, done)).isNull();

		String expired = read(bookHome(patient, homeSlot(c, 540, "PROVIDER_SUPPLIED"), "PROVIDER_SUPPLIED", HOME_ADDRESS, key())
				.andExpect(status().isCreated()), "$.id");
		jdbc.update("update appointments.appointments set created_at = now() - interval '13 hours' where id = ?::uuid", expired);
		appointmentService.expireOverdue();
		assertThat(statusOf(expired)).isEqualTo("EXPIRED");
		assertThat(jdbc.queryForObject("select visit_address_enc from appointments.appointments where id = ?::uuid", String.class, expired)).isNull();
	}

	@Test
	void aRescheduleKeepsTheAddress_andNeedsTheAcknowledgementAgain() throws Exception {
		Clinic c = clinic();
		String patient = patient();
		String old = read(bookHome(patient, homeSlot(c, 300, "PROVIDER_SUPPLIED"), "PROVIDER_SUPPLIED", HOME_ADDRESS, key())
				.andExpect(status().isCreated()), "$.id");
		String target = homeSlot(c, 420, "PATIENT_SUPPLIED");
		mvc.perform(json(as(post("/api/v1/appointments/" + old + "/reschedule"), patient), "{\"slotId\":\"" + target + "\"}")
				.header("Idempotency-Key", key())).andExpect(status().isUnprocessableContent());
		mvc.perform(json(as(post("/api/v1/appointments/" + old + "/reschedule"), patient),
				"{\"slotId\":\"" + target + "\",\"acknowledgedEquipment\":\"PROVIDER_SUPPLIED\"}").header("Idempotency-Key", key()))
				.andExpect(status().isUnprocessableContent()); // the arrangement shown now is a different one
		mvc.perform(json(as(post("/api/v1/appointments/" + old + "/reschedule"), patient),
				"{\"slotId\":\"" + target + "\",\"acknowledgedEquipment\":\"PATIENT_SUPPLIED\"}").header("Idempotency-Key", key()))
				.andExpect(status().isCreated()).andExpect(jsonPath("$.visitAddress").value(HOME_ADDRESS))
				.andExpect(jsonPath("$.equipmentModel").value("PATIENT_SUPPLIED"));
	}
}
