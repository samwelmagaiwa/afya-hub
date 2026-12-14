package tz.healthcare.modules.appointment;

import static org.assertj.core.api.Assertions.assertThat;
import static org.springframework.test.web.servlet.request.MockMvcRequestBuilders.delete;
import static org.springframework.test.web.servlet.request.MockMvcRequestBuilders.get;
import static org.springframework.test.web.servlet.request.MockMvcRequestBuilders.post;
import static org.springframework.test.web.servlet.result.MockMvcResultMatchers.jsonPath;
import static org.springframework.test.web.servlet.result.MockMvcResultMatchers.status;

import org.junit.jupiter.api.Test;
import org.springframework.test.context.TestPropertySource;
import org.springframework.test.web.servlet.ResultActions;

// The limiter is off so many requests from one test user reach the rules under test; AppointmentLimitsIT proves the limits.
/** Publishing, listing and withdrawing slots, and who can find them (threat model S5, S7, S12, S13). */
@TestPropertySource(properties = "afya.rate-limit.enabled=false")
class AvailabilityIT extends AppointmentTestBase {

	private ResultActions publishRaw(String sub, String body) throws Exception {
		return mvc.perform(json(as(post("/api/v1/professionals/me/availability"), sub), body));
	}

	private ResultActions openSlots(String sub, String professional, String query) throws Exception {
		return mvc.perform(as(get("/api/v1/discovery/providers/" + professional + "/slots" + query), sub));
	}

	@Test
	void aVerifiedNurse_publishesSlots_andOnlyShesSeesThemInHerCalendar() throws Exception {
		Clinic c = clinic();
		publish(c.nurse(), c.facility(), 120, 4, 30).andExpect(status().isCreated()).andExpect(jsonPath("$.length()").value(4))
				.andExpect(jsonPath("$[0].state").value("OPEN")).andExpect(jsonPath("$[0].family").value("NURSING"))
				.andExpect(jsonPath("$[0].facilityId").value(c.facility()));
		mvc.perform(as(get("/api/v1/professionals/me/availability"), c.nurse())).andExpect(status().isOk())
				.andExpect(jsonPath("$.length()").value(4));
		// Another professional has an empty calendar of their own.
		Clinic other = clinic();
		mvc.perform(as(get("/api/v1/professionals/me/availability"), other.nurse())).andExpect(status().isOk())
				.andExpect(jsonPath("$.length()").value(0));
		assertThat(auditCount("AVAILABILITY_PUBLISHED", userId(c.nurse()))).isEqualTo(1);
	}

	@Test
	void aPatient_orAnUnregisteredUser_cannotPublish() throws Exception {
		Clinic c = clinic();
		publish(patient(), c.facility(), 120, 1, 30).andExpect(status().isForbidden());
		publish(newSubject(), c.facility(), 120, 1, 30).andExpect(status().isForbidden());
		mvc.perform(get("/api/v1/professionals/me/availability")).andExpect(status().isUnauthorized());
	}

	@Test
	void anUnverifiedProfessional_orOneNotApprovedAtTheFacility_cannotPublish() throws Exception {
		Clinic c = clinic();
		String pending = newSubject();
		submittedProfessional(pending, "NURSE"); // submitted, never verified
		publish(pending, c.facility(), 120, 1, 30).andExpect(status().isForbidden());

		String unaffiliated = newSubject();
		verify(submittedProfessional(unaffiliated, "NURSE")); // verified, but not approved at this facility
		publish(unaffiliated, c.facility(), 120, 1, 30).andExpect(status().isUnprocessableContent());

		// Suspended after publishing: no longer allowed to publish more.
		jdbc.update("update professionals.professional_profiles set profile_status = 'SUSPENDED' where id = ?::uuid",
				c.professional());
		publish(c.nurse(), c.facility(), 120, 1, 30).andExpect(status().isForbidden());
	}

	@Test
	void theFacilityMustBeVerified_offerTheService_andTheProfessionMustPractiseIt() throws Exception {
		Clinic c = clinic();
		String start = in(120);
		String end = in(180);
		// a service the profession does not practise, and a mode the service does not allow
		publishRaw(c.nurse(), publishBody(c.facility(), "CONSULTATION", "FACILITY", start, end, 30)).andExpect(status().isUnprocessableContent());
		publishRaw(c.nurse(), publishBody(c.facility(), "NURSING", "TELE_CONSULT", start, end, 30)).andExpect(status().isUnprocessableContent());
		// the facility never declared tele-consultation, or a facility that does not exist
		publishRaw(c.nurse(), publishBody("00000000-0000-0000-0000-000000000000", "NURSING", "FACILITY", start, end, 30))
				.andExpect(status().isUnprocessableContent());
		jdbc.update("update facilities.healthcare_facilities set status = 'SUSPENDED' where id = ?::uuid", c.facility());
		publishRaw(c.nurse(), publishBody(c.facility(), "NURSING", "FACILITY", start, end, 30)).andExpect(status().isUnprocessableContent());
	}

	@Test
	void badWindows_areRefused_andNeverReachTheDatabase() throws Exception {
		Clinic c = clinic();
		String f = c.facility();
		String[][] bad = {
				{ in(-120), in(-60), "30" },            // in the past
				{ in(5), in(35), "30" },                // inside the minimum lead time
				{ in(180), in(120), "30" },             // ends before it starts
				{ in(120), in(120), "30" },             // empty
				{ in(120), in(135), "30" },             // not a whole number of slots
				{ in(120), in(125), "5" },              // slot too short
				{ in(120), in(360), "121" },            // slot too long
				{ in(120), in(120 + 61 * 30), "30" },   // too many slots at once
				{ in(60 * 24 * 61), in(60 * 24 * 61 + 30), "30" }, // beyond the horizon
				{ "9999-12-31T00:00:00Z", "9999-12-31T00:30:00Z", "30" },
				{ "2020-01-01T00:00:00Z", "2020-01-01T00:30:00Z", "30" },
		};
		for (String[] w : bad) {
			int minutes = Integer.parseInt(w[2]);
			var result = publishRaw(c.nurse(), publishBody(f, "NURSING", "FACILITY", w[0], w[1], minutes)).andReturn().getResponse();
			assertThat(result.getStatus()).as(w[0] + " to " + w[1] + " every " + w[2]).isIn(400, 422);
		}
		String[] malformed = { "{}", "{\"facilityId\":\"x\"}", "not json", "[]",
				publishBody(f, "NURSING", "FACILITY", "yesterday", "tomorrow", 30),
				publishBody(f, "nursing", "FACILITY", in(120), in(150), 30),
				publishBody(f, "NURSING", "FACILITY", in(120), in(150), 30).replace("}", ",\"professionalId\":\"" + c.professional() + "\"}"),
				publishBody(f, "NURSING", "FACILITY", in(120), in(150), 30).replace("}", ",\"state\":\"BOOKED\"}") };
		for (String body : malformed) {
			mvc.perform(json(as(post("/api/v1/professionals/me/availability"), c.nurse()), body))
					.andExpect(status().isBadRequest());
		}
		mvc.perform(as(get("/api/v1/professionals/me/availability"), c.nurse())).andExpect(jsonPath("$.length()").value(0));
	}

	@Test
	void aProfessionalCannotBeInTwoPlacesAtOnce_evenAcrossFacilities() throws Exception {
		Clinic c = clinic();
		publish(c.nurse(), c.facility(), 120, 2, 30).andExpect(status().isCreated());
		// the same hour again, and a window that only touches the second slot
		publish(c.nurse(), c.facility(), 120, 1, 30).andExpect(status().isConflict());
		publish(c.nurse(), c.facility(), 150, 2, 30).andExpect(status().isConflict());
		// a second facility where the same nurse also works
		String owner2 = newSubject();
		String facility2 = verifiedFacility(owner2, NURSING);
		affiliate(c.nurse(), facility2, owner2);
		publish(c.nurse(), facility2, 120, 1, 30).andExpect(status().isConflict());
		// adjacent is fine, and nothing was half-published by the failed attempts
		publish(c.nurse(), facility2, 180, 1, 30).andExpect(status().isCreated());
		mvc.perform(as(get("/api/v1/professionals/me/availability"), c.nurse())).andExpect(jsonPath("$.length()").value(3));
	}

	@Test
	void openSlots_areShownToAnySignedInPerson_andOnlyForAVerifiedProviderAtAVerifiedFacility() throws Exception {
		Clinic c = clinic();
		publish(c.nurse(), c.facility(), 120, 3, 30).andExpect(status().isCreated());
		String patient = patient();
		openSlots(patient, c.professional(), "").andExpect(status().isOk()).andExpect(jsonPath("$.items.length()").value(3))
				.andExpect(jsonPath("$.items[0].facilityName").exists()).andExpect(jsonPath("$.items[0].professionalId").doesNotExist());
		openSlots(patient, c.professional(), "?mode=HOME_VISIT").andExpect(jsonPath("$.items.length()").value(0));
		mvc.perform(get("/api/v1/discovery/providers/" + c.professional() + "/slots")).andExpect(status().isUnauthorized());

		// hidden is the same as missing
		openSlots(patient, "00000000-0000-0000-0000-000000000000", "").andExpect(status().isNotFound());
		jdbc.update("update facilities.healthcare_facilities set status = 'SUSPENDED' where id = ?::uuid", c.facility());
		openSlots(patient, c.professional(), "").andExpect(jsonPath("$.items.length()").value(0));
		jdbc.update("update facilities.healthcare_facilities set status = 'VERIFIED' where id = ?::uuid", c.facility());
		jdbc.update("update professionals.professional_profiles set profile_status = 'SUSPENDED' where id = ?::uuid", c.professional());
		openSlots(patient, c.professional(), "").andExpect(status().isNotFound());
	}

	@Test
	void openSlotQueries_areBounded() throws Exception {
		Clinic c = clinic();
		String patient = patient();
		for (String q : new String[] { "?size=0", "?size=101", "?mode=nonsense", "?from=not-a-date", "?facilityId=x",
				"?from=" + in(0) + "&to=" + in(60 * 24 * 40), "?from=9999-12-31T00:00:00Z", "?to=1900-01-01T00:00:00Z" }) {
			int s = openSlots(patient, c.professional(), q).andReturn().getResponse().getStatus();
			assertThat(s).as(q).isIn(400, 422);
		}
	}

	@Test
	void aSlotCanBeWithdrawn_onlyByItsOwner_andNotWhileBooked() throws Exception {
		Clinic c = clinic();
		String slot = oneSlot(c, 120);
		Clinic other = clinic();
		mvc.perform(as(delete("/api/v1/professionals/me/availability/" + slot), other.nurse())).andExpect(status().isNotFound());
		mvc.perform(as(delete("/api/v1/professionals/me/availability/" + slot), patient())).andExpect(status().isForbidden());

		String patient = patient();
		String appointment = booked(patient, slot);
		mvc.perform(as(delete("/api/v1/professionals/me/availability/" + slot), c.nurse())).andExpect(status().isConflict());
		mvc.perform(json(as(post("/api/v1/appointments/" + appointment + "/cancel"), patient), "")).andExpect(status().isOk());

		mvc.perform(as(delete("/api/v1/professionals/me/availability/" + slot), c.nurse())).andExpect(status().isNoContent());
		mvc.perform(as(delete("/api/v1/professionals/me/availability/" + slot), c.nurse())).andExpect(status().isNoContent()); // again: no change
		openSlots(patient, c.professional(), "").andExpect(jsonPath("$.items.length()").value(0));
		book(patient, slot, key()).andExpect(status().isNotFound());
		assertThat(auditCount("AVAILABILITY_WITHDRAWN", userId(c.nurse()))).isEqualTo(1);
	}

	@Test
	void aProfessional_cannotHoardMoreOpenSlotsThanTheLimit() throws Exception {
		Clinic c = clinic();
		// 5 requests of 60 slots of 10 minutes fill 300; the next is refused. Spread over days so nothing overlaps.
		for (int day = 0; day < 5; day++) {
			publish(c.nurse(), c.facility(), 60L * 24 * (day + 1), 60, 10).andExpect(status().isCreated());
		}
		publish(c.nurse(), c.facility(), 60L * 24 * 7, 1, 30).andExpect(status().isUnprocessableContent());
	}
}
