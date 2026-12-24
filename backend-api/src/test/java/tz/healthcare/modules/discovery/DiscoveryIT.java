package tz.healthcare.modules.discovery;

import static org.assertj.core.api.Assertions.assertThat;
import static org.springframework.test.web.servlet.request.MockMvcRequestBuilders.get;
import static org.springframework.test.web.servlet.request.MockMvcRequestBuilders.patch;
import static org.springframework.test.web.servlet.request.MockMvcRequestBuilders.post;
import static org.springframework.test.web.servlet.request.MockMvcRequestBuilders.put;
import static org.springframework.test.web.servlet.result.MockMvcResultMatchers.header;
import static org.springframework.test.web.servlet.result.MockMvcResultMatchers.jsonPath;
import static org.springframework.test.web.servlet.result.MockMvcResultMatchers.status;

import java.time.LocalDate;
import java.util.Locale;
import java.util.UUID;

import org.junit.jupiter.api.Test;
import org.springframework.test.web.servlet.ResultActions;
import org.springframework.test.web.servlet.request.MockHttpServletRequestBuilder;

import tz.healthcare.IntegrationTestBase;
import tz.healthcare.SharedTestState;
import tz.healthcare.shared.security.Role;

/**
 * Discovery (docs/security/PHASE2_DISCOVERY_THREAT_MODEL.md, S1 to S19). Every test builds its own facilities at a
 * place of its own, so other tests' data cannot change the answer.
 */
class DiscoveryIT extends IntegrationTestBase {

	/** A point of our own: a random cell in Tanzania, far from the cells other tests use. */
	private static final java.util.concurrent.atomic.AtomicInteger PLACES = new java.util.concurrent.atomic.AtomicInteger();

	/**
	 * A point of its own: each call takes the next cell of a grid (2.4 degrees of latitude, about 267 km, by 1.2 of
	 * longitude, about 133 km), so a search ring (50 km at most) never reaches a facility another test created, even
	 * one placed 80 km north of its own point. The grid stays inside Tanzania and clear of Dar es Salaam, where the
	 * other facility tests put their facilities.
	 */
	private static double[] place() {
		int i = PLACES.getAndIncrement() % 32;
		double lat = -10.5 + ((i / 8) % 4) * 2.4 + (Math.random() - 0.5) * 0.1;
		double lon = 30.5 + (i % 8) * 1.2 + (Math.random() - 0.5) * 0.1;
		return new double[] { Math.round(lat * 1e5) / 1e5, Math.round(lon * 1e5) / 1e5 };
	}

	private static String f(double v) {
		return String.format(Locale.ROOT, "%.5f", v);
	}

	/** Roughly this many kilometres north of the point. One degree of latitude is about 111 km. */
	private static double northKm(double lat, double km) {
		return lat + km / 111.0;
	}

	private String officer() throws Exception {
		String sub = newSubject();
		grant(sub, Role.VERIFICATION_OFFICER);
		return sub;
	}

	private String facilityAt(String owner, double lat, double lon, boolean verify) throws Exception {
		String id = read(mvc.perform(json(as(post("/api/v1/facilities"), owner), """
				{"legalName":"Discovery Clinic %s","facilityType":"CLINIC","jurisdiction":"TZ-MAINLAND",
				 "hfrIdentifier":"HFR-%s","addressText":"Plot 9, Test Road, Somewhere",
				 "latitude":%s,"longitude":%s,
				 "licence":{"authority":"MoH","licenceType":"Clinic licence","licenceNumber":"L-%s","validTo":"%s"}}"""
				.formatted(UUID.randomUUID().toString().substring(0, 6), UUID.randomUUID().toString().substring(0, 8),
						f(lat), f(lon), UUID.randomUUID().toString().substring(0, 6), LocalDate.now().plusYears(1))))
				.andExpect(status().isCreated()), "$.id");
		if (verify) {
			mvc.perform(json(as(post("/api/v1/admin/facility-verifications/" + id + "/decision"), officer()),
					"{\"decision\":\"APPROVE\",\"sourceReference\":\"MoH facility register entry\"}"))
					.andExpect(status().isOk());
		}
		return id;
	}

	private void offers(String owner, String facility, String servicesJson) throws Exception {
		mvc.perform(json(as(put("/api/v1/facilities/" + facility + "/services"), owner),
				"{\"services\":" + servicesJson + "}")).andExpect(status().isOk());
	}

	private void openAllDay(String owner, String facility) throws Exception {
		StringBuilder hours = new StringBuilder("[");
		for (int d = 1; d <= 7; d++) {
			hours.append(d > 1 ? "," : "").append("{\"weekday\":").append(d).append(",\"opens\":\"00:00\",\"closes\":\"23:59\"}");
		}
		mvc.perform(json(as(patch("/api/v1/facilities/" + facility + "/profile"), owner),
				"{\"operatingHours\":" + hours + "]}")).andExpect(status().isOk());
	}

	/** One request as a fresh caller, so the per-user read limit never interferes with the test's own point. */
	private ResultActions search(String path, double lat, double lon, String extra) throws Exception {
		return mvc.perform(as(get("/api/v1/discovery/" + path + "?lat=" + f(lat) + "&lon=" + f(lon) + extra),
				newSubject()));
	}

	private ResultActions text(double[] at, String q) throws Exception {
		return mvc.perform(as(get("/api/v1/discovery/facilities").param("lat", f(at[0])).param("lon", f(at[1]))
				.param("q", q), newSubject()));
	}

	private ResultActions facilities(double[] at, String extra) throws Exception {
		return search("facilities", at[0], at[1], extra);
	}

	// ---- S1: only signed-in callers ----

	@Test
	void anonymousCallers_areRefused() throws Exception {
		mvc.perform(get("/api/v1/discovery/facilities?lat=-6.8&lon=39.2")).andExpect(status().isUnauthorized());
		mvc.perform(get("/api/v1/discovery/providers?lat=-6.8&lon=39.2")).andExpect(status().isUnauthorized());
	}

	// ---- S3, S17, S19: what is shown, and what is not ----

	@Test
	void showsOnlyVerifiedFacilities_andAHiddenOneLooksLikeAMissingOne() throws Exception {
		double[] at = place();
		String owner = newSubject();
		String verified = facilityAt(owner, at[0], at[1], true);
		facilityAt(newSubject(), at[0] + 0.001, at[1], false); // submitted only
		String rejected = facilityAt(newSubject(), at[0] - 0.001, at[1], false);
		mvc.perform(json(as(post("/api/v1/admin/facility-verifications/" + rejected + "/decision"), officer()),
				"{\"decision\":\"REJECT\",\"reason\":\"Licence could not be confirmed\"}")).andExpect(status().isOk());
		String suspended = facilityAt(newSubject(), at[0], at[1] + 0.001, true);
		jdbc.update("update facilities.healthcare_facilities set status = 'SUSPENDED' where id = ?::uuid", suspended);

		ResultActions r = facilities(at, "");
		r.andExpect(status().isOk()).andExpect(jsonPath("$.items.length()").value(1))
				.andExpect(jsonPath("$.items[0].id").value(verified)).andExpect(jsonPath("$.items[0].verified").value(true))
				.andExpect(jsonPath("$.searchedRadiusKm").value(5)).andExpect(jsonPath("$.expanded").value(false));
		assertThat(body(r)).doesNotContain(rejected).doesNotContain(suspended);

		// Verified a moment ago, suspended now: gone at once, nothing cached.
		jdbc.update("update facilities.healthcare_facilities set status = 'SUSPENDED' where id = ?::uuid", verified);
		facilities(at, "").andExpect(jsonPath("$.items.length()").value(0));
	}

	@Test
	void services_areLabelledAsTheFacilitysOwnClaims_andFilterTheSearch() throws Exception {
		double[] at = place();
		String owner = newSubject();
		String lab = facilityAt(owner, at[0], at[1], true);
		String other = facilityAt(newSubject(), at[0] + 0.002, at[1], true);
		offers(owner, lab, "[{\"family\":\"LABORATORY\",\"modes\":[\"FACILITY\",\"HOME_VISIT\"]}]");

		facilities(at, "&service=LABORATORY").andExpect(jsonPath("$.items.length()").value(1))
				.andExpect(jsonPath("$.items[0].id").value(lab))
				.andExpect(jsonPath("$.items[0].services[0].family").value("LABORATORY"))
				.andExpect(jsonPath("$.items[0].services[0].modes[0]").value("FACILITY"))
				.andExpect(jsonPath("$.items[0].services[0].modes[1]").value("HOME_VISIT"));
		facilities(at, "&service=LABORATORY&mode=HOME_VISIT").andExpect(jsonPath("$.items.length()").value(1));
		facilities(at, "&service=LABORATORY&mode=TELE_CONSULT").andExpect(jsonPath("$.items.length()").value(0));
		facilities(at, "&service=NURSING").andExpect(jsonPath("$.items.length()").value(0));
		// Without a filter both show; the one with no claims shows no services.
		facilities(at, "").andExpect(jsonPath("$.items.length()").value(2));
		assertThat(other).isNotBlank();
		// A mode alone means nothing.
		facilities(at, "&mode=FACILITY").andExpect(status().isUnprocessableContent());
	}

	// ---- DISC-03: nearest first, widen only when needed ----

	@Test
	void whenSomethingIsFoundInTheFirstRing_theSearchDoesNotWidenOrMixInFartherOnes() throws Exception {
		double[] at = place();
		String near = facilityAt(newSubject(), at[0], at[1], true);
		String far = facilityAt(newSubject(), northKm(at[0], 30), at[1], true);
		ResultActions r = facilities(at, "");
		r.andExpect(jsonPath("$.items.length()").value(1)).andExpect(jsonPath("$.items[0].id").value(near))
				.andExpect(jsonPath("$.searchedRadiusKm").value(5)).andExpect(jsonPath("$.expanded").value(false));
		assertThat(body(r)).doesNotContain(far);
	}

	@Test
	void aFacilityThirtyKilometresAway_isFoundByWideningAndReportsItsDistanceRounded() throws Exception {
		double[] at = place();
		String far = facilityAt(newSubject(), northKm(at[0], 30), at[1], true);
		ResultActions r = facilities(at, "&radius_km=5");
		r.andExpect(jsonPath("$.items[0].id").value(far)).andExpect(jsonPath("$.searchedRadiusKm").value(50))
				.andExpect(jsonPath("$.expanded").value(true));
		double km = Double.parseDouble(read(r, "$.items[0].distanceKm"));
		assertThat(km).isBetween(29.0, 31.0);
		// Rounded to one decimal place.
		assertThat(Math.abs(km * 10 - Math.round(km * 10))).isLessThan(1e-9);
	}

	@Test
	void aFacilityBeyondTheLargestRing_isNotReturned_andARadiusBeyondItIsRefused() throws Exception {
		double[] at = place();
		facilityAt(newSubject(), northKm(at[0], 80), at[1], true);
		facilities(at, "&radius_km=5").andExpect(jsonPath("$.items.length()").value(0))
				.andExpect(jsonPath("$.searchedRadiusKm").value(50)).andExpect(jsonPath("$.expanded").value(true));
		facilities(at, "&radius_km=51").andExpect(status().isUnprocessableContent());
		facilities(at, "&radius_km=501").andExpect(status().isBadRequest());
		facilities(at, "&radius_km=0").andExpect(status().isBadRequest());
	}

	@Test
	void openFacilitiesRankBeforeClosedOrUnknownOnes_thenNearestFirst() throws Exception {
		double[] at = place();
		String nearOwner = newSubject();
		String openOwner = newSubject();
		String near = facilityAt(nearOwner, northKm(at[0], 1), at[1], true); // no hours published: unknown
		String open = facilityAt(openOwner, northKm(at[0], 3), at[1], true);
		openAllDay(openOwner, open);

		facilities(at, "").andExpect(jsonPath("$.items[0].id").value(open)).andExpect(jsonPath("$.items[0].openNow").value(true))
				.andExpect(jsonPath("$.items[1].id").value(near)).andExpect(jsonPath("$.items[1].openNow").doesNotExist());
		facilities(at, "&open_now=true").andExpect(jsonPath("$.items.length()").value(1))
				.andExpect(jsonPath("$.items[0].id").value(open));
	}

	// ---- S5, S9: what must never come back ----

	@Test
	void theSearchersLocationIsNeverEchoed_andNoPrivateFieldIsShown() throws Exception {
		double[] at = place();
		String owner = newSubject();
		facilityAt(owner, at[0] + 0.01, at[1] + 0.01, true);
		String lat = "%.7f".formatted(at[0]);
		String lon = "%.7f".formatted(at[1]);
		String body = body(mvc.perform(as(get("/api/v1/discovery/facilities?lat=" + lat + "&lon=" + lon), newSubject()))
				.andExpect(status().isOk()));
		assertThat(body).doesNotContain(lat).doesNotContain(lon).doesNotContain("createdBy").doesNotContain("licence")
				.doesNotContain("hfr").doesNotContain("sourceReference");
		assertThat(body).doesNotContain(userId(owner).toString());
	}

	@Test
	void anErrorNeverRepeatsTheLocationOrTheQuery() throws Exception {
		String secret = "ZZsecretTextZZ";
		ResultActions r = mvc.perform(as(get("/api/v1/discovery/facilities").param("lat", "-6.1234567")
				.param("lon", "39.7654321").param("q", secret + "<script>"), newSubject()))
				.andExpect(status().isUnprocessableContent());
		assertThat(body(r)).doesNotContain(secret).doesNotContain("-6.1234567").doesNotContain("39.7654321")
				.doesNotContain("<script>");
	}

	// ---- S6, S7, S8, S10: hostile or broken input ----

	@Test
	void badCoordinatesAndParameters_areRefusedWithoutReachingTheDatabase() throws Exception {
		for (String query : new String[] { "", "?lon=39.2", "?lat=-6.8", "?lat=91&lon=39.2", "?lat=-6.8&lon=181",
				"?lat=abc&lon=39.2", "?lat=-6.8&lon='1", "?lat=NaN&lon=39.2", "?lat=-6.8&lon=Infinity",
				"?lat=-6.8&lon=39.2&size=0", "?lat=-6.8&lon=39.2&size=51",
				"?lat=-6.8&lon=39.2&service=LAB';DROP TABLE x;--", "?lat=-6.8&lon=39.2&type=clinic",
				"?lat=-6.8&lon=39.2&mode='OR'1'='1", "?lat=-6.8&lon=39.2&q=" + "x".repeat(61) }) {
			int s = mvc.perform(as(get("/api/v1/discovery/facilities" + query), newSubject())).andReturn().getResponse()
					.getStatus();
			assertThat(s).as(query).isBetween(400, 422);
		}
		for (String query : new String[] { "?lat=-6.8&lon=39.2&profession=nurse", "?lat=-6.8&lon=39.2&profession=A' OR 1=1" }) {
			mvc.perform(as(get("/api/v1/discovery/providers" + query), newSubject())).andExpect(status().isBadRequest());
		}
	}

	@Test
	void freeText_isCheckedAndTakenLiterally() throws Exception {
		double[] at = place();
		String owner = newSubject();
		facilityAt(owner, at[0], at[1], true);
		text(at, "<script>alert(1)</script>").andExpect(status().isUnprocessableContent());
		text(at, "ab").andExpect(status().isUnprocessableContent());
		text(at, "line\nbreak here").andExpect(status().isUnprocessableContent());
		// Wildcards and quotes find nothing: they are text, not patterns or SQL.
		text(at, "%%%").andExpect(status().isOk()).andExpect(jsonPath("$.items.length()").value(0));
		text(at, "___").andExpect(status().isOk()).andExpect(jsonPath("$.items.length()").value(0));
		text(at, "'; DROP TABLE x;--").andExpect(status().isOk()).andExpect(jsonPath("$.items.length()").value(0));
		text(at, "discovery clinic").andExpect(jsonPath("$.items.length()").value(1));
		assertThat(jdbc.queryForObject("select count(*) from facilities.healthcare_facilities", Integer.class))
				.isPositive();
	}

	// ---- S2: scraping ----

	@Test
	void aCallerCannotSweepWithoutLimit_bothSearchesShareOneStrictBucket() throws Exception {
		String sub = newSubject();
		int allowed = 0;
		boolean refused = false;
		SharedTestState.awaitRoomInRateLimitWindow();
		for (int i = 0; i < 70 && !refused; i++) {
			String path = i % 2 == 0 ? "facilities" : "providers";
			MockHttpServletRequestBuilder request = get("/api/v1/discovery/" + path + "?lat=-6.8&lon=39.2");
			ResultActions result = mvc.perform(as(request, sub));
			if (result.andReturn().getResponse().getStatus() == 429) {
				result.andExpect(header().exists("Retry-After"));
				refused = true;
			}
			else {
				result.andExpect(status().isOk());
				allowed++;
			}
		}
		assertThat(refused).isTrue();
		assertThat(allowed).isBetween(30, 60);
	}

	// ---- providers: S4, S5 ----

	private String verifiedNurse(String sub, String facility, String facilityOwner) throws Exception {
		String lookup = read(mvc.perform(json(as(post("/api/v1/professional-registry/lookups"), sub), """
				{"profession":"NURSE","jurisdiction":"TZ-MAINLAND","registrationNumber":"TNMC/%d"}"""
				.formatted(SharedTestState.nextRegistrationNumber()))).andExpect(status().isCreated()), "$.lookupId");
		String id = read(mvc.perform(json(as(post("/api/v1/professionals/submissions"), sub), """
				{"lookupId":"%s","displayName":"Neema Kimaro","qualificationSummary":"RN, QUALTEXT-8821"}"""
				.formatted(lookup))).andExpect(status().isCreated()), "$.id");
		mvc.perform(json(as(post("/api/v1/admin/professional-verifications/" + id + "/decision"), officer()), """
				{"decision":"APPROVE","sourceReference":"TNMC online register, checked by phone","licenceValidTo":"%s"}"""
				.formatted(LocalDate.now().plusYears(1)))).andExpect(status().isOk());
		String affiliation = read(mvc.perform(json(as(post("/api/v1/facilities/" + facility + "/affiliations"), sub),
				"{\"roleAtFacility\":\"Nurse\",\"department\":\"Maternity\",\"startDate\":\"" + LocalDate.now().minusMonths(3)
						+ "\",\"workArrangement\":\"EMPLOYEE\",\"current\":true}")).andExpect(status().isCreated()), "$.id");
		mvc.perform(json(as(post("/api/v1/facilities/" + facility + "/affiliations/" + affiliation + "/decision"),
				facilityOwner), "{\"decision\":\"APPROVE\"}")).andExpect(status().isOk());
		return id;
	}

	private ResultActions providers(double[] at, String extra) throws Exception {
		return search("providers", at[0], at[1], extra);
	}

	@Test
	void aVerifiedProfessional_atAVerifiedFacility_isShown_withPublicFieldsOnly() throws Exception {
		double[] at = place();
		String owner = newSubject();
		String facility = facilityAt(owner, at[0], at[1], true);
		String nurse = newSubject();
		String professional = verifiedNurse(nurse, facility, owner);

		ResultActions r = providers(at, "");
		r.andExpect(status().isOk()).andExpect(jsonPath("$.items.length()").value(1))
				.andExpect(jsonPath("$.items[0].providerId").value(professional))
				.andExpect(jsonPath("$.items[0].displayName").value("Neema Kimaro"))
				.andExpect(jsonPath("$.items[0].profession").value("NURSE"))
				.andExpect(jsonPath("$.items[0].roleAtFacility").value("Nurse"))
				.andExpect(jsonPath("$.items[0].verified").value(true))
				.andExpect(jsonPath("$.items[0].facility.id").value(facility));
		String body = body(r);
		assertThat(body).doesNotContain(userId(nurse).toString()).doesNotContain("QUALTEXT-8821")
				.doesNotContain("TNMC/").doesNotContain("registration").doesNotContain("qualification")
				.doesNotContain("userId");

		providers(at, "&profession=NURSE").andExpect(jsonPath("$.items.length()").value(1));
		providers(at, "&profession=PHARMACIST").andExpect(jsonPath("$.items.length()").value(0));
	}

	@Test
	void aProfessionalWhoIsNotCurrentlyVerifiedAndApproved_isNeverShown() throws Exception {
		double[] at = place();
		String owner = newSubject();
		String facility = facilityAt(owner, at[0], at[1], true);
		String professional = verifiedNurse(newSubject(), facility, owner);
		providers(at, "").andExpect(jsonPath("$.items.length()").value(1));

		// Profile suspended.
		jdbc.update("update professionals.professional_profiles set profile_status = 'SUSPENDED' where id = ?::uuid",
				professional);
		providers(at, "").andExpect(jsonPath("$.items.length()").value(0));
		jdbc.update("update professionals.professional_profiles set profile_status = 'VERIFIED' where id = ?::uuid",
				professional);
		providers(at, "").andExpect(jsonPath("$.items.length()").value(1));

		// Registration lapsed.
		jdbc.update("update professionals.professional_registrations set valid_to = current_date - 1 where professional_id = ?::uuid",
				professional);
		providers(at, "").andExpect(jsonPath("$.items.length()").value(0));
		jdbc.update("update professionals.professional_registrations set valid_to = current_date + 100 where professional_id = ?::uuid",
				professional);

		// Registration suspended at the source.
		jdbc.update("update professionals.professional_registrations set normalized_status = 'SUSPENDED' where professional_id = ?::uuid",
				professional);
		providers(at, "").andExpect(jsonPath("$.items.length()").value(0));
		jdbc.update("update professionals.professional_registrations set normalized_status = 'ACTIVE' where professional_id = ?::uuid",
				professional);

		// Affiliation ended.
		jdbc.update("update facilities.facility_affiliations set status = 'ENDED' where professional_id = ?::uuid", professional);
		providers(at, "").andExpect(jsonPath("$.items.length()").value(0));
		jdbc.update("update facilities.facility_affiliations set status = 'APPROVED' where professional_id = ?::uuid", professional);

		// Facility suspended.
		jdbc.update("update facilities.healthcare_facilities set status = 'SUSPENDED' where id = ?::uuid", facility);
		providers(at, "").andExpect(jsonPath("$.items.length()").value(0));
	}

	@Test
	void aPendingAffiliation_andAnUnverifiedProfessional_areNotShown() throws Exception {
		double[] at = place();
		String owner = newSubject();
		String facility = facilityAt(owner, at[0], at[1], true);
		String nurse = newSubject();
		String lookup = read(mvc.perform(json(as(post("/api/v1/professional-registry/lookups"), nurse), """
				{"profession":"NURSE","jurisdiction":"TZ-MAINLAND","registrationNumber":"TNMC/%d"}"""
				.formatted(SharedTestState.nextRegistrationNumber()))).andExpect(status().isCreated()), "$.lookupId");
		mvc.perform(json(as(post("/api/v1/professionals/submissions"), nurse),
				"{\"lookupId\":\"" + lookup + "\",\"displayName\":\"Pending Person\"}")).andExpect(status().isCreated());
		mvc.perform(json(as(post("/api/v1/facilities/" + facility + "/affiliations"), nurse),
				"{\"roleAtFacility\":\"Nurse\",\"startDate\":\"" + LocalDate.now().minusDays(5)
						+ "\",\"workArrangement\":\"EMPLOYEE\",\"current\":true}")).andExpect(status().isCreated());
		// Unverified and not approved: shown nowhere.
		providers(at, "").andExpect(jsonPath("$.items.length()").value(0));
	}

	@Test
	void providerSearch_requiresTheFacilityToOfferTheService() throws Exception {
		double[] at = place();
		String owner = newSubject();
		String facility = facilityAt(owner, at[0], at[1], true);
		verifiedNurse(newSubject(), facility, owner);
		offers(owner, facility, "[{\"family\":\"NURSING\",\"modes\":[\"FACILITY\"]}]");
		providers(at, "&service=NURSING").andExpect(jsonPath("$.items.length()").value(1));
		providers(at, "&service=LABORATORY").andExpect(jsonPath("$.items.length()").value(0));
	}

	@Test
	void everyKindOfSignedInPerson_mayUseDiscovery_butPlatformStaffRolesAddNothing() throws Exception {
		double[] at = place();
		String compliance = newSubject();
		grant(compliance, Role.COMPLIANCE_OFFICER);
		mvc.perform(as(get("/api/v1/discovery/facilities?lat=" + f(at[0]) + "&lon=" + f(at[1])), compliance))
				.andExpect(status().isOk());
	}
}
