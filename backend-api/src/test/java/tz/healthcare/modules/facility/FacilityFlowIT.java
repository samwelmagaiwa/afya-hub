package tz.healthcare.modules.facility;

import static org.assertj.core.api.Assertions.assertThat;
import static org.springframework.test.web.servlet.request.MockMvcRequestBuilders.get;
import static org.springframework.test.web.servlet.request.MockMvcRequestBuilders.post;
import static org.springframework.test.web.servlet.result.MockMvcResultMatchers.jsonPath;
import static org.springframework.test.web.servlet.result.MockMvcResultMatchers.status;

import java.time.LocalDate;
import java.util.UUID;

import org.junit.jupiter.api.Test;

import tz.healthcare.IntegrationTestBase;
import tz.healthcare.shared.security.Role;

/**
 * See PHASE1_THREAT_MODEL.md: facility context comes from membership (never from the client), non-members cannot even
 * confirm a facility exists, facilities are verified separately, and nobody approves their own affiliation.
 */
class FacilityFlowIT extends IntegrationTestBase {

	private static String facilityJson(String lat, String lon, String licenceEnd) {
		return """
				{"legalName":"Mwanga Clinic %s","facilityType":"CLINIC","jurisdiction":"TZ-MAINLAND",
				 "hfrIdentifier":"HFR-%s","addressText":"Plot 5, Samora Avenue, Dar es Salaam",
				 "latitude":%s,"longitude":%s,
				 "licence":{"authority":"MoH","licenceType":"Clinic licence","licenceNumber":"L-%s","validTo":"%s"}}"""
				.formatted(UUID.randomUUID().toString().substring(0, 6), UUID.randomUUID().toString().substring(0, 8), lat,
						lon, UUID.randomUUID().toString().substring(0, 6), licenceEnd);
	}

	private static String valid() {
		return facilityJson("-6.79", "39.21", LocalDate.now().plusYears(1).toString());
	}

	private String register(String sub) throws Exception {
		return read(mvc.perform(json(as(post("/api/v1/facilities"), sub), valid())).andExpect(status().isCreated())
				.andExpect(jsonPath("$.status").value("SUBMITTED")).andExpect(jsonPath("$.myRole").value("ADMIN")), "$.id");
	}

	private String officer() throws Exception {
		String sub = newSubject();
		grant(sub, Role.VERIFICATION_OFFICER);
		return sub;
	}

	private String verifiedFacility(String adminSub) throws Exception {
		String id = register(adminSub);
		mvc.perform(json(as(post("/api/v1/admin/facility-verifications/" + id + "/decision"), officer()),
				"{\"decision\":\"APPROVE\",\"sourceReference\":\"MoH facility register entry\"}")).andExpect(status().isOk())
				.andExpect(jsonPath("$.status").value("VERIFIED"));
		return id;
	}

	private String professional(String sub) throws Exception {
		String lookup = read(mvc.perform(json(as(post("/api/v1/professional-registry/lookups"), sub), """
				{"profession":"NURSE","jurisdiction":"TZ-MAINLAND","registrationNumber":"TNMC/%d"}"""
				.formatted(100000 + (int) (Math.random() * 899999)))).andExpect(status().isCreated()), "$.lookupId");
		return read(mvc.perform(json(as(post("/api/v1/professionals/submissions"), sub),
				"{\"lookupId\":\"%s\",\"displayName\":\"Neema Kimaro\"}".formatted(lookup))).andExpect(status().isCreated()), "$.id");
	}

	@Test
	void theCreator_becomesAdmin_andOthersCannotEvenConfirmTheFacilityExists() throws Exception {
		String owner = newSubject();
		String stranger = newSubject();
		String id = register(owner);
		mvc.perform(as(get("/api/v1/facilities/" + id), owner)).andExpect(status().isOk())
				.andExpect(jsonPath("$.latitude").value(-6.79)).andExpect(jsonPath("$.licences[0].licenceType").value("Clinic licence"));
		mvc.perform(as(get("/api/v1/facilities/mine"), owner)).andExpect(jsonPath("$[0].id").value(id));
		var denied = mvc.perform(as(get("/api/v1/facilities/" + id), stranger)).andExpect(status().isNotFound());
		var missing = mvc.perform(as(get("/api/v1/facilities/" + UUID.randomUUID()), stranger)).andExpect(status().isNotFound());
		assertThat(body(denied)).isEqualTo(body(missing)).doesNotContain("Mwanga");
		mvc.perform(as(get("/api/v1/facilities/mine"), stranger)).andExpect(jsonPath("$").isEmpty());
		mvc.perform(as(get("/api/v1/facilities/" + id), officer())).andExpect(status().isOk());
	}

	@Test
	void badLocationsLicencesAndExtraFields_areRefused() throws Exception {
		String sub = newSubject();
		String future = LocalDate.now().plusYears(1).toString();
		for (String bad : new String[] { facilityJson("39.21", "-6.79", future), facilityJson("0", "0", future),
				facilityJson("51.5", "-0.12", future), facilityJson("-6.79", "39.21", LocalDate.now().minusDays(1).toString()),
				facilityJson("-6.79", "39.21", future).replace("\"CLINIC\"", "\"CASTLE\""),
				facilityJson("-6.79", "39.21", future).replace("}}", "},\"status\":\"VERIFIED\"}") }) {
			int code = mvc.perform(json(as(post("/api/v1/facilities"), sub), bad)).andReturn().getResponse().getStatus();
			assertThat(code).as(bad).isIn(400, 422);
		}
		mvc.perform(as(get("/api/v1/facilities/mine"), sub)).andExpect(jsonPath("$").isEmpty());
	}

	@Test
	void aUserCannotFloodTheQueue() throws Exception {
		String sub = newSubject();
		for (int i = 0; i < 5; i++) {
			register(sub);
		}
		mvc.perform(json(as(post("/api/v1/facilities"), sub), valid())).andExpect(status().isUnprocessableContent());
	}

	@Test
	void onlyAnOfficer_decides_withEvidence_andNeverOnTheirOwnSubmission() throws Exception {
		String owner = newSubject();
		String id = register(owner);
		String url = "/api/v1/admin/facility-verifications/" + id + "/decision";
		mvc.perform(json(as(post(url), owner), "{\"decision\":\"APPROVE\",\"sourceReference\":\"I say so\"}"))
				.andExpect(status().isForbidden());
		String officer = officer();
		mvc.perform(json(as(post(url), officer), "{\"decision\":\"APPROVE\"}")).andExpect(status().isUnprocessableContent());
		mvc.perform(json(as(post(url), officer), "{\"decision\":\"REJECT\"}")).andExpect(status().isUnprocessableContent());
		mvc.perform(json(as(post(url), officer), "{\"decision\":\"REJECT\",\"reason\":\"Licence number not found\"}"))
				.andExpect(status().isOk()).andExpect(jsonPath("$.status").value("REJECTED"));
		mvc.perform(json(as(post(url), officer), "{\"decision\":\"APPROVE\",\"sourceReference\":\"Second look at register\"}"))
				.andExpect(status().isConflict());
		// An officer who submitted a facility cannot approve it.
		String both = newSubject();
		grant(both, Role.VERIFICATION_OFFICER);
		String own = register(both);
		mvc.perform(json(as(post("/api/v1/admin/facility-verifications/" + own + "/decision"), both),
				"{\"decision\":\"APPROVE\",\"sourceReference\":\"MoH facility register entry\"}")).andExpect(status().isForbidden());
	}

	@Test
	void affiliation_needsAVerifiedFacility_aProfessionalProfile_andTheFacilityAdminsApproval() throws Exception {
		String admin = newSubject();
		String nurse = newSubject();
		String unverified = register(admin);
		String verified = verifiedFacility(admin);
		String request = "{\"roleAtFacility\":\"Nurse\",\"department\":\"Maternity\"}";

		// No professional profile yet.
		mvc.perform(json(as(post("/api/v1/facilities/" + verified + "/affiliations"), nurse), request))
				.andExpect(status().isUnprocessableContent());
		professional(nurse);
		// An unverified facility looks like it does not exist.
		mvc.perform(json(as(post("/api/v1/facilities/" + unverified + "/affiliations"), nurse), request))
				.andExpect(status().isNotFound());
		String affiliation = read(mvc.perform(json(as(post("/api/v1/facilities/" + verified + "/affiliations"), nurse), request))
				.andExpect(status().isCreated()).andExpect(jsonPath("$.status").value("PENDING")), "$.id");
		mvc.perform(json(as(post("/api/v1/facilities/" + verified + "/affiliations"), nurse), request))
				.andExpect(status().isConflict());

		String decide = "/api/v1/facilities/" + verified + "/affiliations/" + affiliation + "/decision";
		// The professional cannot approve themself, and nor can a stranger.
		mvc.perform(json(as(post(decide), nurse), "{\"decision\":\"APPROVE\"}")).andExpect(status().isNotFound());
		mvc.perform(json(as(post(decide), newSubject()), "{\"decision\":\"APPROVE\"}")).andExpect(status().isNotFound());
		mvc.perform(as(get("/api/v1/facilities/" + verified + "/affiliations"), nurse)).andExpect(status().isNotFound());
		mvc.perform(as(get("/api/v1/facilities/" + verified + "/affiliations"), admin))
				.andExpect(jsonPath("$[0].id").value(affiliation));
		mvc.perform(json(as(post(decide), admin), "{\"decision\":\"PROMOTE\"}")).andExpect(status().isBadRequest());
		mvc.perform(json(as(post(decide), admin), "{\"decision\":\"APPROVE\"}")).andExpect(status().isOk())
				.andExpect(jsonPath("$.status").value("APPROVED"));
		mvc.perform(json(as(post(decide), admin), "{\"decision\":\"REJECT\"}")).andExpect(status().isConflict());
	}

	@Test
	void aFacilityAdminWhoIsAlsoAProfessional_cannotApproveTheirOwnAffiliation() throws Exception {
		String admin = newSubject();
		String facility = verifiedFacility(admin);
		professional(admin);
		String affiliation = read(mvc.perform(json(as(post("/api/v1/facilities/" + facility + "/affiliations"), admin),
				"{\"roleAtFacility\":\"Nurse\"}")).andExpect(status().isCreated()), "$.id");
		mvc.perform(json(as(post("/api/v1/facilities/" + facility + "/affiliations/" + affiliation + "/decision"), admin),
				"{\"decision\":\"APPROVE\"}")).andExpect(status().isForbidden());
	}

	@Test
	void anAffiliationIdFromAnotherFacility_isNotFoundUnderThisOne() throws Exception {
		String adminA = newSubject();
		String adminB = newSubject();
		String facilityA = verifiedFacility(adminA);
		String facilityB = verifiedFacility(adminB);
		String nurse = newSubject();
		professional(nurse);
		String affiliation = read(mvc.perform(json(as(post("/api/v1/facilities/" + facilityA + "/affiliations"), nurse),
				"{\"roleAtFacility\":\"Nurse\"}")).andExpect(status().isCreated()), "$.id");
		// B's admin tries to approve A's request through B's own facility path.
		mvc.perform(json(as(post("/api/v1/facilities/" + facilityB + "/affiliations/" + affiliation + "/decision"), adminB),
				"{\"decision\":\"APPROVE\"}")).andExpect(status().isNotFound());
		// And through A's path, B's admin is not a member.
		mvc.perform(json(as(post("/api/v1/facilities/" + facilityA + "/affiliations/" + affiliation + "/decision"), adminB),
				"{\"decision\":\"APPROVE\"}")).andExpect(status().isNotFound());
		assertThat(jdbc.queryForObject("select status from facilities.facility_affiliations where id = ?::uuid", String.class,
				affiliation)).isEqualTo("PENDING");
	}

	@Test
	void aSuspendedFacility_cannotApproveAffiliations() throws Exception {
		String admin = newSubject();
		String facility = verifiedFacility(admin);
		String nurse = newSubject();
		professional(nurse);
		String affiliation = read(mvc.perform(json(as(post("/api/v1/facilities/" + facility + "/affiliations"), nurse),
				"{\"roleAtFacility\":\"Nurse\"}")).andExpect(status().isCreated()), "$.id");
		mvc.perform(json(as(post("/api/v1/admin/facility-verifications/" + facility + "/suspension"), officer()),
				"{\"reason\":\"Licence withdrawn by the council\"}")).andExpect(status().isOk());
		mvc.perform(json(as(post("/api/v1/facilities/" + facility + "/affiliations/" + affiliation + "/decision"), admin),
				"{\"decision\":\"APPROVE\"}")).andExpect(status().isUnprocessableContent());
	}

	@Test
	void ordinaryUsers_cannotUseTheOfficerRoutes() throws Exception {
		String sub = newSubject();
		mvc.perform(as(get("/api/v1/admin/facility-verifications"), sub)).andExpect(status().isForbidden());
		mvc.perform(json(as(post("/api/v1/admin/facility-verifications/" + UUID.randomUUID() + "/decision"), sub),
				"{\"decision\":\"APPROVE\",\"sourceReference\":\"anything at all\"}")).andExpect(status().isForbidden());
	}
}
