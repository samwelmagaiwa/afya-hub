package tz.healthcare.modules.facility;

import static org.assertj.core.api.Assertions.assertThat;
import static org.springframework.test.web.servlet.request.MockMvcRequestBuilders.get;
import static org.springframework.test.web.servlet.request.MockMvcRequestBuilders.patch;
import static org.springframework.test.web.servlet.request.MockMvcRequestBuilders.post;
import static org.springframework.test.web.servlet.result.MockMvcResultMatchers.jsonPath;
import static org.springframework.test.web.servlet.result.MockMvcResultMatchers.status;

import java.sql.SQLException;
import java.time.LocalDate;
import java.util.UUID;

import org.junit.jupiter.api.Test;
import org.springframework.jdbc.BadSqlGrammarException;

/**
 * See PHASE1_THREAT_MODEL.md (facility details): search shows verified facilities only and only a public summary;
 * affiliation periods are consistent; licences count only once an officer verifies them; facility-owned fields
 * change only through an administrator and every change is kept in an append-only history.
 */
class FacilityDetailsIT extends FacilityTestBase {

	// ---- search ----

	@Test
	void search_findsVerifiedFacilitiesOnly_andShowsAPublicSummary() throws Exception {
		String owner = newSubject();
		String verified = verifiedFacility(owner);
		String unverified = register(newSubject());
		String name = jdbc.queryForObject("select legal_name from facilities.healthcare_facilities where id = ?::uuid",
				String.class, verified);
		String unverifiedName = jdbc.queryForObject("select legal_name from facilities.healthcare_facilities where id = ?::uuid",
				String.class, unverified);
		String caller = newSubject();

		var found = mvc.perform(as(get("/api/v1/facilities/search").param("q", name), caller)).andExpect(status().isOk())
				.andExpect(jsonPath("$[0].id").value(verified)).andExpect(jsonPath("$[0].displayName").value(name));
		assertThat(body(found)).doesNotContain("licence", "latitude", "hfrIdentifier", "createdBy", "status");
		mvc.perform(as(get("/api/v1/facilities/search").param("q", unverifiedName), caller)).andExpect(status().isOk())
				.andExpect(jsonPath("$").isEmpty());
		mvc.perform(as(get("/api/v1/facilities/search").param("q", name).param("type", "PHARMACY"), caller))
				.andExpect(jsonPath("$").isEmpty());
		mvc.perform(get("/api/v1/facilities/search").param("q", name)).andExpect(status().isUnauthorized());
	}

	@Test
	void search_refusesShortOrOversizedInput_andTreatsWildcardsAsLiteralText() throws Exception {
		String caller = newSubject();
		verifiedFacility(newSubject());
		for (String bad : new String[] { "ab", "x".repeat(61), "   " }) {
			int code = mvc.perform(as(get("/api/v1/facilities/search").param("q", bad), caller)).andReturn()
					.getResponse().getStatus();
			assertThat(code).as(bad).isIn(400, 422);
		}
		// "%%%" and "___" must not match everything.
		mvc.perform(as(get("/api/v1/facilities/search").param("q", "%%%"), caller)).andExpect(status().isOk())
				.andExpect(jsonPath("$").isEmpty());
		mvc.perform(as(get("/api/v1/facilities/search").param("q", "___"), caller)).andExpect(status().isOk())
				.andExpect(jsonPath("$").isEmpty());
		mvc.perform(as(get("/api/v1/facilities/search").param("q", "Mwanga").param("size", "21"), caller))
				.andExpect(status().isBadRequest());
		mvc.perform(as(get("/api/v1/facilities/search").param("q", "Mwanga").param("type", "x'; drop table"), caller))
				.andExpect(status().isBadRequest());
	}

	// ---- affiliation details ----

	@Test
	void affiliationPeriod_mustBeConsistent() throws Exception {
		String admin = newSubject();
		String facility = verifiedFacility(admin);
		String nurse = newSubject();
		professional(nurse);
		String today = LocalDate.now().toString();
		String past = LocalDate.now().minusYears(2).toString();
		String url = "/api/v1/facilities/" + facility + "/affiliations";
		String base = "{\"roleAtFacility\":\"Nurse\",\"workArrangement\":\"EMPLOYEE\",";

		// refused: missing fields, current with an end date, not current without one, end before start, future end
		for (String bad : new String[] { base + "\"current\":true}",
				base + "\"startDate\":\"" + past + "\"}",
				base + "\"startDate\":\"" + past + "\",\"current\":true,\"endDate\":\"" + today + "\"}",
				base + "\"startDate\":\"" + past + "\",\"current\":false}",
				base + "\"startDate\":\"" + today + "\",\"current\":false,\"endDate\":\"" + past + "\"}",
				base + "\"startDate\":\"" + past + "\",\"current\":false,\"endDate\":\"" + LocalDate.now().plusDays(5) + "\"}",
				base.replace("EMPLOYEE", "BOSS") + "\"startDate\":\"" + past + "\",\"current\":true}",
				base + "\"startDate\":\"" + LocalDate.now().plusYears(3) + "\",\"current\":true}",
				base + "\"startDate\":\"" + past + "\",\"current\":true,\"status\":\"APPROVED\"}" }) {
			int code = mvc.perform(json(as(post(url), nurse), bad)).andReturn().getResponse().getStatus();
			assertThat(code).as(bad).isIn(400, 422);
		}
		// accepted: a past affiliation that has ended
		mvc.perform(json(as(post(url), nurse), base + "\"startDate\":\"" + past + "\",\"current\":false,\"endDate\":\""
				+ LocalDate.now().minusYears(1) + "\"}")).andExpect(status().isCreated())
				.andExpect(jsonPath("$.workArrangement").value("EMPLOYEE")).andExpect(jsonPath("$.current").value(false))
				.andExpect(jsonPath("$.status").value("PENDING"));
	}

	// ---- licences ----

	@Test
	void aLicenceCountsOnlyAfterAnOfficerVerifiesIt() throws Exception {
		String admin = newSubject();
		String facility = verifiedFacility(admin);
		mvc.perform(as(get("/api/v1/facilities/" + facility), admin)).andExpect(jsonPath("$.operational").value(true))
				.andExpect(jsonPath("$.licences[0].status").value("VERIFIED")).andExpect(jsonPath("$.licences[0].valid").value(true));

		String body = "{\"authority\":\"MoH\",\"licenceType\":\"Pharmacy licence\",\"licenceNumber\":\"P-" + UUID.randomUUID()
				+ "\",\"validTo\":\"" + LocalDate.now().plusYears(2) + "\"}";
		String licence = read(mvc.perform(json(as(post("/api/v1/facilities/" + facility + "/licences"), admin), body))
				.andExpect(status().isCreated()).andExpect(jsonPath("$.status").value("SUBMITTED"))
				.andExpect(jsonPath("$.valid").value(false)), "$.id");
		// the same licence twice is a conflict
		mvc.perform(json(as(post("/api/v1/facilities/" + facility + "/licences"), admin), body))
				.andExpect(status().isConflict());
		// someone else cannot add one, and cannot learn the facility exists
		mvc.perform(json(as(post("/api/v1/facilities/" + facility + "/licences"), newSubject()), body))
				.andExpect(status().isNotFound());

		String officer = officer();
		String decide = "/api/v1/admin/facility-verifications/" + facility + "/licences/" + licence + "/decision";
		mvc.perform(json(as(post(decide), admin), "{\"decision\":\"APPROVE\",\"sourceReference\":\"checked\"}"))
				.andExpect(status().isForbidden());
		mvc.perform(json(as(post(decide), officer), "{\"decision\":\"APPROVE\"}")).andExpect(status().isUnprocessableContent());
		mvc.perform(json(as(post(decide), officer), "{\"decision\":\"REJECT\",\"reason\":\"short\"}"))
				.andExpect(status().isUnprocessableContent());
		mvc.perform(json(as(post(decide), officer), "{\"decision\":\"APPROVE\",\"sourceReference\":\"MoH register, licence P\"}"))
				.andExpect(status().isOk()).andExpect(jsonPath("$.status").value("VERIFIED"));
		mvc.perform(json(as(post(decide), officer), "{\"decision\":\"APPROVE\",\"sourceReference\":\"MoH register, licence P\"}"))
				.andExpect(status().isConflict());
		// a licence of another facility id is not found through this facility
		mvc.perform(json(as(post("/api/v1/admin/facility-verifications/" + verifiedFacility(newSubject()) + "/licences/"
				+ licence + "/decision"), officer), "{\"decision\":\"APPROVE\",\"sourceReference\":\"MoH register\"}"))
				.andExpect(status().isNotFound());
	}

	@Test
	void aFacilityWithOnlyAnExpiredOrRejectedLicence_isNotOperational() throws Exception {
		String admin = newSubject();
		String facility = verifiedFacility(admin);
		jdbc.update("update facilities.facility_licences set valid_to = current_date - 1 where facility_id = ?::uuid", facility);
		mvc.perform(as(get("/api/v1/facilities/" + facility), admin)).andExpect(jsonPath("$.status").value("VERIFIED"))
				.andExpect(jsonPath("$.operational").value(false)).andExpect(jsonPath("$.licences[0].valid").value(false));
		jdbc.update("update facilities.facility_licences set valid_to = current_date + 30, status = 'REJECTED' where facility_id = ?::uuid",
				facility);
		mvc.perform(as(get("/api/v1/facilities/" + facility), admin)).andExpect(jsonPath("$.operational").value(false));
	}

	// ---- profile, hours and history ----

	@Test
	void profileChanges_areHistoryRecorded_andOnlyAdminsMakeThem() throws Exception {
		String admin = newSubject();
		String facility = register(admin);
		String patch = "{\"tradingName\":\"Mwanga Care\",\"addressText\":\"Plot 9, Ali Hassan Mwinyi Road\","
				+ "\"latitude\":-6.8,\"longitude\":39.25,\"operatingHours\":[{\"weekday\":1,\"opens\":\"08:00\",\"closes\":\"17:00\"},"
				+ "{\"weekday\":6,\"opens\":\"09:00\",\"closes\":\"13:00\"}]}";
		mvc.perform(json(as(patch("/api/v1/facilities/" + facility + "/profile"), admin), patch)).andExpect(status().isOk())
				.andExpect(jsonPath("$.tradingName").value("Mwanga Care")).andExpect(jsonPath("$.latitude").value(-6.8))
				.andExpect(jsonPath("$.operatingHours.length()").value(2))
				.andExpect(jsonPath("$.operatingHours[0].weekday").value(1));

		var history = mvc.perform(as(get("/api/v1/facilities/" + facility + "/changes"), admin)).andExpect(status().isOk());
		String text = body(history);
		assertThat(text).contains("TRADING_NAME", "ADDRESS", "LOCATION", "OPERATING_HOURS", "Plot 9");
		// an identical update records nothing new
		long before = jdbc.queryForObject("select count(*) from facilities.facility_change_events where facility_id = ?::uuid",
				Long.class, facility);
		mvc.perform(json(as(patch("/api/v1/facilities/" + facility + "/profile"), admin), patch)).andExpect(status().isOk());
		assertThat(jdbc.queryForObject("select count(*) from facilities.facility_change_events where facility_id = ?::uuid",
				Long.class, facility)).isEqualTo(before);

		String stranger = newSubject();
		mvc.perform(json(as(patch("/api/v1/facilities/" + facility + "/profile"), stranger), patch)).andExpect(status().isNotFound());
		mvc.perform(as(get("/api/v1/facilities/" + facility + "/changes"), stranger)).andExpect(status().isNotFound());
		mvc.perform(as(get("/api/v1/facilities/" + facility + "/changes"), officer())).andExpect(status().isOk());
		assertThat(auditCount("FACILITY_UPDATED", userId(admin))).isEqualTo(1);
	}

	@Test
	void badProfileInput_isRefused_andChangesNothing() throws Exception {
		String admin = newSubject();
		String facility = register(admin);
		String url = "/api/v1/facilities/" + facility + "/profile";
		for (String bad : new String[] { "{\"latitude\":-6.8}", "{\"latitude\":0,\"longitude\":0}",
				"{\"operatingHours\":[{\"weekday\":8,\"opens\":\"08:00\",\"closes\":\"17:00\"}]}",
				"{\"operatingHours\":[{\"weekday\":1,\"opens\":\"18:00\",\"closes\":\"09:00\"}]}",
				"{\"operatingHours\":[{\"weekday\":1,\"opens\":\"08:00\",\"closes\":\"09:00\"},{\"weekday\":1,\"opens\":\"10:00\",\"closes\":\"11:00\"}]}",
				"{\"addressText\":\"x\"}", "{\"status\":\"VERIFIED\"}", "{\"legalName\":\"Other\"}" }) {
			int code = mvc.perform(json(as(patch(url), admin), bad)).andReturn().getResponse().getStatus();
			assertThat(code).as(bad).isIn(400, 422);
		}
		assertThat(jdbc.queryForObject("select count(*) from facilities.facility_change_events where facility_id = ?::uuid",
				Long.class, facility)).isZero();
	}

	@Test
	void theChangeHistory_cannotBeEdited() throws Exception {
		String admin = newSubject();
		String facility = register(admin);
		mvc.perform(json(as(patch("/api/v1/facilities/" + facility + "/profile"), admin), "{\"tradingName\":\"Renamed\"}"))
				.andExpect(status().isOk());
		var thrown = org.assertj.core.api.Assertions.catchThrowable(() -> jdbc
				.update("update facilities.facility_change_events set new_value = 'tampered' where facility_id = ?::uuid", facility));
		assertThat(thrown).isInstanceOf(BadSqlGrammarException.class);
		assertThat(((SQLException) org.assertj.core.api.Assertions.assertThat(thrown).rootCause().actual()).getMessage())
				.contains("append-only");
	}

	// ---- branches ----

	@Test
	void branches_areManagedByAdminsOnly_andClosedNotDeleted() throws Exception {
		String admin = newSubject();
		String facility = verifiedFacility(admin);
		String url = "/api/v1/facilities/" + facility + "/branches";
		String branch = "{\"name\":\"Kinondoni\",\"addressText\":\"Plot 1, Kinondoni Road\",\"latitude\":-6.78,\"longitude\":39.25}";
		String id = read(mvc.perform(json(as(post(url), admin), branch)).andExpect(status().isCreated())
				.andExpect(jsonPath("$.status").value("ACTIVE")), "$.id");
		mvc.perform(json(as(post(url), admin), branch)).andExpect(status().isConflict());
		mvc.perform(json(as(post(url), admin), branch.replace("-6.78", "51.5").replace("39.25", "-0.1")))
				.andExpect(status().isUnprocessableContent());
		mvc.perform(json(as(post(url), newSubject()), branch.replace("Kinondoni", "Other"))).andExpect(status().isNotFound());
		mvc.perform(as(get(url), admin)).andExpect(jsonPath("$.length()").value(1));
		mvc.perform(as(get(url), newSubject())).andExpect(status().isNotFound());

		mvc.perform(as(post(url + "/" + id + "/closure"), newSubject())).andExpect(status().isNotFound());
		mvc.perform(as(post(url + "/" + id + "/closure"), admin)).andExpect(status().isOk())
				.andExpect(jsonPath("$.status").value("CLOSED"));
		mvc.perform(as(post(url + "/" + id + "/closure"), admin)).andExpect(status().isConflict());
		// a branch id from another facility is not found through this one
		mvc.perform(as(post("/api/v1/facilities/" + verifiedFacility(newSubject()) + "/branches/" + id + "/closure"), admin))
				.andExpect(status().isNotFound());
		assertThat(body(mvc.perform(as(get("/api/v1/facilities/" + facility + "/changes"), admin))))
				.contains("BRANCH_ADDED", "BRANCH_CLOSED");
	}

	@Test
	void aRejectedFacility_cannotBeChanged() throws Exception {
		String admin = newSubject();
		String facility = register(admin);
		mvc.perform(json(as(post("/api/v1/admin/facility-verifications/" + facility + "/decision"), officer()),
				"{\"decision\":\"REJECT\",\"reason\":\"The licence is not in the register\"}")).andExpect(status().isOk());
		mvc.perform(json(as(patch("/api/v1/facilities/" + facility + "/profile"), admin), "{\"tradingName\":\"New\"}"))
				.andExpect(status().isUnprocessableContent());
		assertThat(jdbc.queryForObject("select status from facilities.facility_licences where facility_id = ?::uuid",
				String.class, facility)).isEqualTo("REJECTED");
	}
}
