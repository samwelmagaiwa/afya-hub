package tz.healthcare.modules.facility;

import static org.springframework.test.web.servlet.request.MockMvcRequestBuilders.post;
import static org.springframework.test.web.servlet.result.MockMvcResultMatchers.jsonPath;
import static org.springframework.test.web.servlet.result.MockMvcResultMatchers.status;

import java.time.LocalDate;
import java.util.UUID;

import tz.healthcare.IntegrationTestBase;
import tz.healthcare.SharedTestState;
import tz.healthcare.shared.security.Role;

/** Shared set-up for the facility integration tests. */
abstract class FacilityTestBase extends IntegrationTestBase {

	protected static String affiliationBody() {
		return "{\"roleAtFacility\":\"Nurse\",\"department\":\"Maternity\",\"startDate\":\""
				+ LocalDate.now().minusMonths(3) + "\",\"workArrangement\":\"EMPLOYEE\",\"current\":true}";
	}

	protected static String facilityJson(String lat, String lon, String licenceEnd) {
		return """
				{"legalName":"Mwanga Clinic %s","facilityType":"CLINIC","jurisdiction":"TZ-MAINLAND",
				 "hfrIdentifier":"HFR-%s","addressText":"Plot 5, Samora Avenue, Dar es Salaam",
				 "latitude":%s,"longitude":%s,
				 "licence":{"authority":"MoH","licenceType":"Clinic licence","licenceNumber":"L-%s","validTo":"%s"}}"""
				.formatted(UUID.randomUUID().toString().substring(0, 6), UUID.randomUUID().toString().substring(0, 8), lat,
						lon, UUID.randomUUID().toString().substring(0, 6), licenceEnd);
	}

	protected static String valid() {
		return facilityJson("-6.79", "39.21", LocalDate.now().plusYears(1).toString());
	}

	protected String register(String sub) throws Exception {
		return read(mvc.perform(json(as(post("/api/v1/facilities"), sub), valid())).andExpect(status().isCreated())
				.andExpect(jsonPath("$.status").value("SUBMITTED")).andExpect(jsonPath("$.myRole").value("OWNER")), "$.id");
	}

	protected String officer() throws Exception {
		String sub = newSubject();
		grant(sub, Role.VERIFICATION_OFFICER);
		return sub;
	}

	protected String verifiedFacility(String adminSub) throws Exception {
		String id = register(adminSub);
		mvc.perform(json(as(post("/api/v1/admin/facility-verifications/" + id + "/decision"), officer()),
				"{\"decision\":\"APPROVE\",\"sourceReference\":\"MoH facility register entry\"}")).andExpect(status().isOk())
				.andExpect(jsonPath("$.status").value("VERIFIED"));
		return id;
	}

	protected String professional(String sub) throws Exception {
		String lookup = read(mvc.perform(json(as(post("/api/v1/professional-registry/lookups"), sub), """
				{"profession":"NURSE","jurisdiction":"TZ-MAINLAND","registrationNumber":"TNMC/%d"}"""
				.formatted(SharedTestState.nextRegistrationNumber()))).andExpect(status().isCreated()), "$.lookupId");
		return read(mvc.perform(json(as(post("/api/v1/professionals/submissions"), sub),
				"{\"lookupId\":\"%s\",\"displayName\":\"Neema Kimaro\"}".formatted(lookup))).andExpect(status().isCreated()), "$.id");
	}

}
