package tz.healthcare.modules.nursing;

import static org.springframework.test.web.servlet.request.MockMvcRequestBuilders.get;
import static org.springframework.test.web.servlet.request.MockMvcRequestBuilders.post;
import static org.springframework.test.web.servlet.request.MockMvcRequestBuilders.put;
import static org.springframework.test.web.servlet.result.MockMvcResultMatchers.status;

import java.util.UUID;

import org.springframework.test.web.servlet.ResultActions;

import tz.healthcare.modules.encounter.EncounterTestBase;
import tz.healthcare.shared.security.Role;

/** Set-up for the nursing tests: clinical reviewers, a published procedure, and the record calls. */
abstract class NursingTestBase extends EncounterTestBase {

	protected static final String ADMIN = "/api/v1/admin/nursing-procedures";

	protected String reviewer() throws Exception {
		String sub = newSubject();
		grant(sub, Role.CLINICAL_REVIEWER);
		return sub;
	}

	/** A code no other test uses: the database is shared by the tests of one class. */
	protected static String code() {
		return "PROC_" + UUID.randomUUID().toString().replace("-", "").substring(0, 12).toUpperCase();
	}

	/** A complete definition. {@code extra} is spliced in before the items, e.g. {@code "requiresPrescription":true,}. */
	protected static String content(String professions, String modes, boolean prescription, String items) {
		return """
				{"name":"Wound dressing","summary":"Clean and dress a minor wound.",
				 "authorizedProfessions":%s,"locationModes":%s,"expectedMinutes":30,
				 "requiresPrescription":%s,"requiresReferral":false,
				 "prerequisites":"Patient identified and consent given.","exclusionCriteria":"Deep or infected wounds.",
				 "escalationInstructions":"Refer to a doctor if the wound is deep, infected or bleeding heavily.",
				 "infectionPrevention":"Wash hands, wear gloves, use a sterile field.",
				 "wasteDisposal":"Sharps in the sharps box, dressings in the clinical waste bin.",
				 "postProcedureInstructions":"Keep the dressing dry and return in two days.",
				 "documentationTemplate":"Wound site, size, dressing used, patient response.",
				 "items":%s}""".formatted(professions, modes, prescription, items);
	}

	protected static final String BASIC_ITEMS = "[{\"name\":\"Dressing pack\",\"kind\":\"CONSUMABLE\",\"responsible\":\"PROVIDER\",\"note\":\"\"}]";
	protected static final String PATIENT_ITEMS = "[{\"name\":\"Prescribed antibiotic cream\",\"kind\":\"MEDICATION\","
			+ "\"responsible\":\"PATIENT\",\"note\":\"Bring the prescribed tube.\"}]";

	protected static String standard() {
		return content("[\"NURSE\",\"MIDWIFE\"]", "[\"FACILITY\",\"HOME_VISIT\"]", false, BASIC_ITEMS);
	}

	protected ResultActions draft(String sub, String code, String content) throws Exception {
		return mvc.perform(json(as(post(ADMIN), sub), "{\"code\":\"" + code + "\",\"content\":" + content + "}"));
	}

	protected ResultActions edit(String sub, String id, String content) throws Exception {
		return mvc.perform(json(as(put(ADMIN + "/" + id), sub), content));
	}

	protected ResultActions approve(String sub, String id) throws Exception {
		return mvc.perform(as(post(ADMIN + "/" + id + "/approval"), sub));
	}

	protected ResultActions retire(String sub, String id) throws Exception {
		return mvc.perform(as(post(ADMIN + "/" + id + "/retirement"), sub));
	}

	/** Writes a draft by one reviewer and publishes it by another. Returns the definition id. */
	protected String publish(String code, String content) throws Exception {
		String id = read(draft(reviewer(), code, content).andExpect(status().isCreated()), "$.id");
		approve(reviewer(), id).andExpect(status().isOk());
		return id;
	}

	protected ResultActions published(String sub, String code) throws Exception {
		return mvc.perform(as(get("/api/v1/nursing/procedures/" + code), sub));
	}

	protected static String performed(String code) {
		return recordBody(code, "PERFORMED", "true", "true", "null", "null", "true", "true", "\"Dressing changed, wound clean.\"");
	}

	protected static String recordBody(String code, String outcome, String suitability, String equipment,
			String prescription, String patientItems, String waste, String instructions, String note) {
		return "{\"procedureCode\":\"" + code + "\",\"outcome\":\"" + outcome + "\",\"suitabilityChecked\":" + suitability
				+ ",\"equipmentChecked\":" + equipment + ",\"prescriptionVerified\":" + prescription
				+ ",\"patientItemsVerified\":" + patientItems + ",\"wasteDisposed\":" + waste + ",\"instructionsGiven\":"
				+ instructions + ",\"note\":" + note + "}";
	}

	protected ResultActions perform(String sub, String encounter, String body, String key) throws Exception {
		return mvc.perform(json(as(post("/api/v1/encounters/" + encounter + "/nursing-procedures"), sub), body)
				.header("Idempotency-Key", key));
	}

	protected ResultActions procedures(String sub, String encounter) throws Exception {
		return mvc.perform(as(get("/api/v1/encounters/" + encounter + "/nursing-procedures"), sub));
	}
}
