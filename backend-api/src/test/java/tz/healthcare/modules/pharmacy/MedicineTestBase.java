package tz.healthcare.modules.pharmacy;

import static org.springframework.test.web.servlet.request.MockMvcRequestBuilders.post;
import static org.springframework.test.web.servlet.request.MockMvcRequestBuilders.put;
import static org.springframework.test.web.servlet.result.MockMvcResultMatchers.status;

import java.time.LocalDate;
import java.util.UUID;

import org.springframework.test.web.servlet.ResultActions;

import tz.healthcare.shared.security.Role;

/** Listed medicines and stock, for the catalogue and order tests. */
abstract class MedicineTestBase extends PharmacyTestBase {

	protected static final LocalDate LATER = LocalDate.now().plusMonths(8);

	protected String reviewerSubject() throws Exception {
		String sub = newSubject();
		grant(sub, Role.CLINICAL_REVIEWER);
		return sub;
	}

	protected static String uniqueName() {
		return "Testamine" + UUID.randomUUID().toString().substring(0, 8);
	}

	protected static String entry(String ingredient, boolean controlled) {
		return entry(ingredient, controlled, true);
	}

	protected static String entry(String ingredient, boolean controlled, boolean prescriptionRequired) {
		return """
				{"ingredient":"%s","brand":"Brandex","strength":"500 mg","dosageForm":"CAPSULE","packSize":21,
				 "packUnit":"capsules","prescriptionRequired":%s,"controlled":%s,"restricted":false}"""
				.formatted(ingredient, prescriptionRequired, controlled);
	}

	protected ResultActions create(String sub, String body) throws Exception {
		return mvc.perform(json(as(post("/api/v1/admin/medicines"), sub), body));
	}

	/** An entry added by one reviewer and approved by another. */
	protected String listed(String ingredient, boolean controlled) throws Exception {
		return listedFrom(entry(ingredient, controlled));
	}

	protected String listedFrom(String body) throws Exception {
		String id = read(create(reviewerSubject(), body).andExpect(status().isCreated()), "$.id");
		mvc.perform(as(post("/api/v1/admin/medicines/" + id + "/approval"), reviewerSubject())).andExpect(status().isOk());
		return id;
	}

	protected static String stockBody(String medicine, String batch, LocalDate expiry, int quantity, int price) {
		return "{\"medicineId\":\"%s\",\"batchNumber\":\"%s\",\"expiryDate\":\"%s\",\"quantity\":%d,\"unitPriceTzs\":%d}"
				.formatted(medicine, batch, expiry, quantity, price);
	}

	protected ResultActions stock(String sub, String facility, String body) throws Exception {
		return mvc.perform(json(as(put("/api/v1/pharmacies/" + facility + "/stock"), sub), body));
	}
}
