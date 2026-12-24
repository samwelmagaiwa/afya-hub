package tz.healthcare.modules.pharmacy;

import static org.assertj.core.api.Assertions.assertThat;
import static org.springframework.test.web.servlet.request.MockMvcRequestBuilders.get;
import static org.springframework.test.web.servlet.request.MockMvcRequestBuilders.post;
import static org.springframework.test.web.servlet.request.MockMvcRequestBuilders.put;
import static org.springframework.test.web.servlet.result.MockMvcResultMatchers.jsonPath;
import static org.springframework.test.web.servlet.result.MockMvcResultMatchers.status;

import java.time.LocalDate;
import java.util.UUID;

import org.junit.jupiter.api.Test;
import org.springframework.test.web.servlet.ResultActions;

import tz.healthcare.shared.security.Role;

/** Catalogue governance, pharmacy stock, recalls and search (PHASE6B). */
class MedicineIT extends PharmacyTestBase {

	private String reviewerSubject() throws Exception {
		String sub = newSubject();
		grant(sub, Role.CLINICAL_REVIEWER);
		return sub;
	}

	private static String uniqueName() {
		return "Testamine" + UUID.randomUUID().toString().substring(0, 8);
	}

	private static String entry(String ingredient, boolean controlled) {
		return """
				{"ingredient":"%s","brand":"Brandex","strength":"500 mg","dosageForm":"CAPSULE","packSize":21,
				 "packUnit":"capsules","prescriptionRequired":true,"controlled":%s,"restricted":false}"""
				.formatted(ingredient, controlled);
	}

	private ResultActions create(String sub, String body) throws Exception {
		return mvc.perform(json(as(post("/api/v1/admin/medicines"), sub), body));
	}

	/** An entry added by one reviewer and approved by another. */
	private String listed(String ingredient, boolean controlled) throws Exception {
		String id = read(create(reviewerSubject(), entry(ingredient, controlled)).andExpect(status().isCreated()), "$.id");
		mvc.perform(as(post("/api/v1/admin/medicines/" + id + "/approval"), reviewerSubject())).andExpect(status().isOk());
		return id;
	}

	private static String stockBody(String medicine, String batch, LocalDate expiry, int quantity, int price) {
		return "{\"medicineId\":\"%s\",\"batchNumber\":\"%s\",\"expiryDate\":\"%s\",\"quantity\":%d,\"unitPriceTzs\":%d}"
				.formatted(medicine, batch, expiry, quantity, price);
	}

	private ResultActions stock(String sub, String facility, String body) throws Exception {
		return mvc.perform(json(as(put("/api/v1/pharmacies/" + facility + "/stock"), sub), body));
	}

	private ResultActions search(String sub, String q) throws Exception {
		return mvc.perform(as(get("/api/v1/medicines").param("q", q), sub));
	}

	private ResultActions availability(String sub, String medicine) throws Exception {
		return mvc.perform(as(get("/api/v1/medicines/" + medicine + "/availability").param("lat", "-6.79")
				.param("lon", "39.21"), sub));
	}

	private static String offerOf(String facility) {
		return "$.items[?(@.facilityId=='" + facility + "')]";
	}

	private static final LocalDate LATER = LocalDate.now().plusMonths(8);

	@Test
	void aCatalogueEntryNeedsTwoReviewers() throws Exception {
		String name = uniqueName();
		String author = reviewerSubject();
		String id = read(create(author, entry(name, false)).andExpect(status().isCreated())
				.andExpect(jsonPath("$.status").value("DRAFT")), "$.id");
		search(patient(), name).andExpect(status().isOk()).andExpect(jsonPath("$.items.length()").value(0));

		mvc.perform(as(post("/api/v1/admin/medicines/" + id + "/approval"), author)).andExpect(status().isForbidden());
		String approver = newSubject();
		UUID approverId = grant(approver, Role.CLINICAL_REVIEWER);
		mvc.perform(as(post("/api/v1/admin/medicines/" + id + "/approval"), approver)).andExpect(status().isOk())
				.andExpect(jsonPath("$.status").value("ACTIVE"));
		search(patient(), name.toUpperCase()).andExpect(status().isOk()).andExpect(jsonPath("$.items[0].id").value(id))
				.andExpect(jsonPath("$.items[0].controlled").doesNotExist());

		create(reviewerSubject(), entry(name, false)).andExpect(status().isConflict());
		assertThat(auditCount("MEDICINE_APPROVED", approverId)).isEqualTo(1);
	}

	@Test
	void onlyReviewersManageTheCatalogue() throws Exception {
		Counter c = counter();
		String id = listed(uniqueName(), false);
		for (String who : new String[] { patient(), c.owner(), c.pharmacist() }) {
			create(who, entry(uniqueName(), false)).andExpect(status().isForbidden());
			mvc.perform(as(post("/api/v1/admin/medicines/" + id + "/withdrawal"), who)).andExpect(status().isForbidden());
			mvc.perform(json(as(post("/api/v1/admin/medicines/" + id + "/recalls"), who), "{\"batchNumber\":\"A1\"}"))
					.andExpect(status().isForbidden());
			mvc.perform(as(get("/api/v1/admin/medicines"), who)).andExpect(status().isForbidden());
		}
		mvc.perform(get("/api/v1/medicines").param("q", "amox")).andExpect(status().isUnauthorized());
		mvc.perform(get("/api/v1/medicines/" + id + "/availability").param("lat", "-6.79").param("lon", "39.21"))
				.andExpect(status().isUnauthorized());
	}

	@Test
	void aReviewerWithoutASecondFactorHasNoCatalogueRights() throws Exception {
		String reviewer = reviewerSubject();
		mvc.perform(post("/api/v1/admin/medicines").header("Authorization", "Bearer " + tokenWithAcr(reviewer, null))
				.contentType("application/json").content(entry(uniqueName(), false))).andExpect(status().isForbidden());
	}

	@Test
	void aControlledProductIsNeverOffered() throws Exception {
		Counter c = counter();
		String name = uniqueName();
		String id = listed(name, true);

		search(patient(), name).andExpect(jsonPath("$.items.length()").value(0));
		availability(patient(), id).andExpect(status().isNotFound());
		stock(c.owner(), c.facility(), stockBody(id, "B1", LATER, 10, 5000)).andExpect(status().isUnprocessableEntity());
	}

	@Test
	void onlyTheVerifiedPharmacysMembersTouchItsStock() throws Exception {
		Counter mine = counter();
		Counter other = counter();
		String id = listed(uniqueName(), false);
		String body = stockBody(id, "lot-7", LATER, 12, 4500);

		stock(mine.owner(), mine.facility(), body).andExpect(status().isOk()).andExpect(jsonPath("$.batchNumber").value("LOT-7"))
				.andExpect(jsonPath("$.quantity").value(12));
		stock(memberOf(mine.facility(), "STAFF"), mine.facility(), stockBody(id, "LOT-7", LATER, 9, 4500))
				.andExpect(status().isOk());

		for (String who : new String[] { other.owner(), patient(), mine.pharmacist(), newSubject() }) {
			stock(who, mine.facility(), body).andExpect(status().isNotFound());
			mvc.perform(as(get("/api/v1/pharmacies/" + mine.facility() + "/stock"), who)).andExpect(status().isNotFound());
		}
		mvc.perform(as(get("/api/v1/pharmacies/" + mine.facility() + "/stock"), mine.owner())).andExpect(status().isOk())
				.andExpect(jsonPath("$.items.length()").value(1)).andExpect(jsonPath("$.items[0].quantity").value(9));
		// Both writes are kept, one row holds the present statement.
		assertThat(jdbc.queryForObject("select count(*) from pharmacy.stock_changes where facility_id = ?::uuid",
				Integer.class, mine.facility())).isEqualTo(2);
	}

	@Test
	void stockInputIsChecked() throws Exception {
		Counter c = counter();
		String id = listed(uniqueName(), false);

		stock(c.owner(), c.facility(), stockBody(id, "B1", LocalDate.now().minusDays(1), 1, 100))
				.andExpect(status().isUnprocessableEntity());
		stock(c.owner(), c.facility(), stockBody(id, "<script>", LATER, 1, 100)).andExpect(status().isUnprocessableEntity());
		stock(c.owner(), c.facility(), stockBody(id, "B1", LATER, -1, 100)).andExpect(status().isBadRequest());
		stock(c.owner(), c.facility(), stockBody(id, "B1", LATER, 1, 0)).andExpect(status().isBadRequest());
		stock(c.owner(), c.facility(), stockBody(UUID.randomUUID().toString(), "B1", LATER, 1, 100))
				.andExpect(status().isUnprocessableEntity());
		String extra = stockBody(id, "B1", LATER, 1, 100).replace("}", ",\"verifiedAt\":\"2020-01-01T00:00:00Z\"}");
		stock(c.owner(), c.facility(), extra).andExpect(status().isBadRequest());
	}

	@Test
	void searchShowsWhoHasItWithoutQuantityOrBatch() throws Exception {
		Counter c = counter();
		String id = listed(uniqueName(), false);
		stock(c.owner(), c.facility(), stockBody(id, "A1", LATER, 0, 1000)).andExpect(status().isOk());
		availability(patient(), id).andExpect(status().isOk()).andExpect(jsonPath("$.items.length()").value(0));

		stock(c.owner(), c.facility(), stockBody(id, "A2", LATER, 3, 5200)).andExpect(status().isOk());
		stock(c.owner(), c.facility(), stockBody(id, "A3", LATER, 5, 4800)).andExpect(status().isOk());
		availability(patient(), id).andExpect(status().isOk()).andExpect(jsonPath("$.items.length()").value(1))
				.andExpect(jsonPath("$.items[0].facilityId").value(c.facility()))
				.andExpect(jsonPath("$.items[0].unitPriceTzs").value(4800))
				.andExpect(jsonPath("$.items[0].stale").value(false))
				.andExpect(jsonPath("$.items[0].quantity").doesNotExist())
				.andExpect(jsonPath("$.items[0].batchNumber").doesNotExist());
		// Far away: nothing.
		mvc.perform(as(get("/api/v1/medicines/" + id + "/availability").param("lat", "-3.37").param("lon", "36.68"),
				patient())).andExpect(jsonPath("$.items.length()").value(0));
		for (String lat : new String[] { "NaN", "91", "Infinity" }) {
			mvc.perform(as(get("/api/v1/medicines/" + id + "/availability").param("lat", lat).param("lon", "39.21"), patient()))
					.andExpect(status().isBadRequest());
		}
	}

	@Test
	void anOldStatementIsMarkedAndThenDropped() throws Exception {
		Counter c = counter();
		String id = listed(uniqueName(), false);
		stock(c.owner(), c.facility(), stockBody(id, "A1", LATER, 3, 5000)).andExpect(status().isOk());
		String age = "update pharmacy.stock set verified_at = now() - (?::int * interval '1 hour') where medicine_id = ?::uuid";

		jdbc.update(age, 25, id);
		availability(patient(), id).andExpect(jsonPath(offerOf(c.facility()) + ".stale").value(true));
		jdbc.update(age, 24 * 7 + 1, id);
		availability(patient(), id).andExpect(jsonPath("$.items.length()").value(0));
	}

	@Test
	void anExpiredBatchIsNotOffered() throws Exception {
		Counter c = counter();
		String id = listed(uniqueName(), false);
		stock(c.owner(), c.facility(), stockBody(id, "A1", LATER, 3, 5000)).andExpect(status().isOk());

		jdbc.update("update pharmacy.stock set expiry_date = current_date - 2 where medicine_id = ?::uuid", id);

		availability(patient(), id).andExpect(jsonPath("$.items.length()").value(0));
		mvc.perform(as(get("/api/v1/pharmacies/" + c.facility() + "/stock"), c.owner()))
				.andExpect(jsonPath("$.items[0].expired").value(true));
	}

	@Test
	void aRecalledBatchIsNotOfferedRestockedOrDispensed() throws Exception {
		Counter c = counter();
		Script s = script();
		String id = listed(uniqueName(), false);
		String batch = "RC-" + UUID.randomUUID().toString().substring(0, 8);
		stock(c.owner(), c.facility(), stockBody(id, batch, LATER, 3, 5000)).andExpect(status().isOk());

		mvc.perform(json(as(post("/api/v1/admin/medicines/" + id + "/recalls"), reviewerSubject()),
				"{\"batchNumber\":\"" + batch.toLowerCase() + "\"}")).andExpect(status().isNoContent());

		availability(patient(), id).andExpect(jsonPath("$.items.length()").value(0));
		stock(c.owner(), c.facility(), stockBody(id, batch, LATER, 3, 5000)).andExpect(status().isUnprocessableEntity());
		mvc.perform(as(get("/api/v1/pharmacies/" + c.facility() + "/stock"), c.owner()))
				.andExpect(jsonPath("$.items[0].recalled").value(true));
		String share = shared(s, c);
		dispense(c.pharmacist(), share, dispensing(line(1, 1, batch, LATER))).andExpect(status().isUnprocessableEntity());
		// Written differently, it is still the same batch.
		String retyped = batch.replace("-", " ").toLowerCase();
		dispense(c.pharmacist(), share, dispensing(line(1, 1, retyped, LATER))).andExpect(status().isUnprocessableEntity());
		stock(c.owner(), c.facility(), stockBody(id, batch.replace("-", ""), LATER, 3, 5000))
				.andExpect(status().isUnprocessableEntity());
		assertThat(dispensings(s.prescription())).isZero();
	}

	@Test
	void aWithdrawnProductDisappears() throws Exception {
		Counter c = counter();
		String name = uniqueName();
		String id = listed(name, false);
		stock(c.owner(), c.facility(), stockBody(id, "A1", LATER, 3, 5000)).andExpect(status().isOk());

		mvc.perform(as(post("/api/v1/admin/medicines/" + id + "/withdrawal"), reviewerSubject())).andExpect(status().isOk());
		mvc.perform(as(get("/api/v1/pharmacies/" + c.facility() + "/stock"), c.owner()))
				.andExpect(jsonPath("$.items[0].withdrawn").value(true));

		search(patient(), name).andExpect(jsonPath("$.items.length()").value(0));
		availability(patient(), id).andExpect(status().isNotFound());
		stock(c.owner(), c.facility(), stockBody(id, "A1", LATER, 3, 5000)).andExpect(status().isUnprocessableEntity());
	}

	@Test
	void searchTextIsOnlyEverText() throws Exception {
		String name = uniqueName();
		listed(name, false);
		for (String q : new String[] { "%%%", "___", "' OR '1'='1", "a\\b'); DROP TABLE pharmacy.medicines;--" }) {
			search(patient(), q).andExpect(status().isOk()).andExpect(jsonPath("$.items.length()").value(0));
		}
		search(patient(), "ab").andExpect(status().isBadRequest());
		search(patient(), "abc\u0000d").andExpect(status().isUnprocessableEntity());
		search(patient(), name).andExpect(jsonPath("$.items.length()").value(1));
		// What was searched for is not in the audit trail.
		assertThat(jdbc.queryForObject("select count(*) from audit.audit_events where details like ?", Integer.class,
				"%" + name + "%")).isZero();
	}
}
