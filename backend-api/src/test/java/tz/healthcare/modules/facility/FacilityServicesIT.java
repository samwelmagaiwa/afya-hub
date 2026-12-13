package tz.healthcare.modules.facility;

import static org.assertj.core.api.Assertions.assertThat;
import static org.springframework.test.web.servlet.request.MockMvcRequestBuilders.get;
import static org.springframework.test.web.servlet.request.MockMvcRequestBuilders.post;
import static org.springframework.test.web.servlet.request.MockMvcRequestBuilders.put;
import static org.springframework.test.web.servlet.result.MockMvcResultMatchers.jsonPath;
import static org.springframework.test.web.servlet.result.MockMvcResultMatchers.status;

import java.util.UUID;

import org.junit.jupiter.api.Test;

/** What a facility says it offers (docs/security/PHASE2_DISCOVERY_THREAT_MODEL.md, S10 to S16). */
class FacilityServicesIT extends FacilityTestBase {

	private static String services(String json) {
		return "{\"services\":" + json + "}";
	}

	private void replace(String sub, String facility, String body, org.springframework.test.web.servlet.ResultMatcher expected)
			throws Exception {
		mvc.perform(json(as(put("/api/v1/facilities/" + facility + "/services"), sub), body)).andExpect(expected);
	}

	@Test
	void anOwner_declaresServices_andRepeatingTheCallChangesNothingMore() throws Exception {
		String owner = newSubject();
		String facility = verifiedFacility(owner);
		String body = services("[{\"family\":\"LABORATORY\",\"modes\":[\"HOME_VISIT\",\"FACILITY\"]},"
				+ "{\"family\":\"CONSULTATION\",\"modes\":[\"TELE_CONSULT\"]}]");
		replace(owner, facility, body, status().isOk());
		replace(owner, facility, body, status().isOk());
		mvc.perform(as(get("/api/v1/facilities/" + facility + "/services"), owner)).andExpect(status().isOk())
				.andExpect(jsonPath("$.length()").value(2)).andExpect(jsonPath("$[0].family").value("CONSULTATION"))
				.andExpect(jsonPath("$[1].family").value("LABORATORY")).andExpect(jsonPath("$[1].modes[0]").value("FACILITY"))
				.andExpect(jsonPath("$[1].modes[1]").value("HOME_VISIT"));
		assertThat(jdbc.queryForObject("select count(*) from facilities.facility_services where facility_id = ?::uuid",
				Integer.class, facility)).isEqualTo(3);

		// Replacing removes what is no longer listed; an empty list clears everything.
		replace(owner, facility, services("[{\"family\":\"NURSING\",\"modes\":[\"FACILITY\"]}]"), status().isOk());
		mvc.perform(as(get("/api/v1/facilities/" + facility + "/services"), owner)).andExpect(jsonPath("$.length()").value(1));
		replace(owner, facility, services("[]"), status().isOk());
		mvc.perform(as(get("/api/v1/facilities/" + facility + "/services"), owner)).andExpect(jsonPath("$.length()").value(0));
	}

	@Test
	void everyChange_isAudited_andInTheFacilitysHistory() throws Exception {
		String owner = newSubject();
		String facility = verifiedFacility(owner);
		UUID ownerId = userId(owner);
		replace(owner, facility, services("[{\"family\":\"NURSING\",\"modes\":[\"FACILITY\"]}]"), status().isOk());
		replace(owner, facility, services("[]"), status().isOk());
		assertThat(auditCount("FACILITY_SERVICES_REPLACED", ownerId)).isEqualTo(2);
		mvc.perform(as(get("/api/v1/facilities/" + facility + "/changes"), owner)).andExpect(status().isOk())
				.andExpect(jsonPath("$[?(@.field == 'SERVICES')].newValue").value(org.hamcrest.Matchers.hasItem("none")))
				.andExpect(jsonPath("$[?(@.field == 'SERVICES')].newValue")
						.value(org.hamcrest.Matchers.hasItem("NURSING:FACILITY")));
	}

	@Test
	void onlyAnOwnerOrAdminOfTheFacility_mayChangeIt_everyoneElseGetsNotFound() throws Exception {
		String owner = newSubject();
		String facility = verifiedFacility(owner);
		String body = services("[{\"family\":\"NURSING\",\"modes\":[\"FACILITY\"]}]");

		// A stranger, a member of another facility, and an officer: nothing to see, nothing to change.
		replace(newSubject(), facility, body, status().isNotFound());
		String otherOwner = newSubject();
		verifiedFacility(otherOwner);
		replace(otherOwner, facility, body, status().isNotFound());
		replace(officer(), facility, body, status().isNotFound());

		// Facility staff may look, but not change.
		String staff = newSubject();
		UUID staffId = userId(staff);
		jdbc.update("insert into facilities.facility_members (facility_id, user_id, member_role) values (?::uuid, ?, 'STAFF')",
				facility, staffId);
		replace(staff, facility, body, status().isNotFound());
		mvc.perform(as(get("/api/v1/facilities/" + facility + "/services"), staff)).andExpect(status().isOk());

		// An administrator may.
		String admin = newSubject();
		jdbc.update("insert into facilities.facility_members (facility_id, user_id, member_role) values (?::uuid, ?, 'ADMIN')",
				facility, userId(admin));
		replace(admin, facility, body, status().isOk());

		// Reading is for members and officers only.
		mvc.perform(as(get("/api/v1/facilities/" + facility + "/services"), newSubject())).andExpect(status().isNotFound());
		mvc.perform(as(get("/api/v1/facilities/" + facility + "/services"), officer())).andExpect(status().isOk());
		mvc.perform(as(get("/api/v1/facilities/" + UUID.randomUUID() + "/services"), owner)).andExpect(status().isNotFound());
	}

	@Test
	void aFacilityCannotClaimWhatItsTypeCannotOffer_orADeliveryTheServiceDoesNotAllow() throws Exception {
		String owner = newSubject();
		String facility = verifiedFacility(owner); // a CLINIC
		replace(owner, facility, services("[{\"family\":\"RADIOLOGY\",\"modes\":[\"FACILITY\"]}]"), status().isUnprocessableContent());
		replace(owner, facility, services("[{\"family\":\"PHARMACY\",\"modes\":[\"FACILITY\"]}]"), status().isUnprocessableContent());
		replace(owner, facility, services("[{\"family\":\"LABORATORY\",\"modes\":[\"TELE_CONSULT\"]}]"), status().isUnprocessableContent());
		replace(owner, facility, services("[{\"family\":\"NURSING\",\"modes\":[\"TELE_CONSULT\"]}]"), status().isUnprocessableContent());
		replace(owner, facility, services("[{\"family\":\"NURSING\",\"modes\":[\"FACILITY\"]},{\"family\":\"NURSING\",\"modes\":[\"HOME_VISIT\"]}]"),
				status().isUnprocessableContent());
		replace(owner, facility, services("[{\"family\":\"DENTISTRY\",\"modes\":[\"FACILITY\"]}]"), status().isUnprocessableContent());
		replace(owner, facility, services("[{\"family\":\"NURSING\",\"modes\":[\"TELEPATHY\"]}]"), status().isUnprocessableContent());
		assertThat(jdbc.queryForObject("select count(*) from facilities.facility_services where facility_id = ?::uuid",
				Integer.class, facility)).isZero();
	}

	@Test
	void malformedBodies_markup_extraFields_andOversizedLists_areRefused() throws Exception {
		String owner = newSubject();
		String facility = verifiedFacility(owner);
		replace(owner, facility, "{}", status().isBadRequest());
		replace(owner, facility, "{\"services\":null}", status().isBadRequest());
		replace(owner, facility, services("[{\"family\":\"<script>alert(1)</script>\",\"modes\":[\"FACILITY\"]}]"), status().isBadRequest());
		replace(owner, facility, services("[{\"family\":\"NURSING\",\"modes\":[]}]"), status().isBadRequest());
		replace(owner, facility, services("[{\"family\":\"NURSING\"}]"), status().isBadRequest());
		replace(owner, facility, services("[{\"family\":\"NURSING\",\"modes\":[\"FACILITY\"],\"status\":\"VERIFIED\"}]"),
				status().isBadRequest());
		replace(owner, facility, "{\"services\":[],\"facilityId\":\"" + UUID.randomUUID() + "\",\"verified\":true}", status().isBadRequest());
		replace(owner, facility, services("[" + "{\"family\":\"NURSING\",\"modes\":[\"FACILITY\"]},".repeat(7)
				+ "{\"family\":\"NURSING\",\"modes\":[\"FACILITY\"]}]"), status().isBadRequest());
		replace(owner, "not-a-uuid", services("[]"), status().isBadRequest());
	}

	@Test
	void aRejectedFacility_cannotChangeItsServices() throws Exception {
		String owner = newSubject();
		String facility = register(owner);
		mvc.perform(json(as(post("/api/v1/admin/facility-verifications/" + facility + "/decision"), officer()),
				"{\"decision\":\"REJECT\",\"reason\":\"Licence could not be confirmed\"}")).andExpect(status().isOk());
		replace(owner, facility, services("[{\"family\":\"NURSING\",\"modes\":[\"FACILITY\"]}]"), status().isUnprocessableContent());
	}
}
