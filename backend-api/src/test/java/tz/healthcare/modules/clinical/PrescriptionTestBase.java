package tz.healthcare.modules.clinical;

import static org.springframework.test.web.servlet.request.MockMvcRequestBuilders.get;
import static org.springframework.test.web.servlet.request.MockMvcRequestBuilders.post;
import static org.springframework.test.web.servlet.result.MockMvcResultMatchers.status;

import java.util.UUID;

import org.springframework.beans.factory.annotation.Autowired;
import org.springframework.test.web.servlet.ResultActions;

import tz.healthcare.modules.encounter.EncounterTestBase;
import tz.healthcare.shared.crypto.FieldCipher;
import tz.healthcare.shared.security.Role;

/** Set-up for the prescription tests: a doctor at a consultation clinic, a started consultation, and the calls. */
abstract class PrescriptionTestBase extends EncounterTestBase {

	protected static final String CONSULTATION = "[{\"family\":\"CONSULTATION\",\"modes\":[\"FACILITY\"]}]";
	protected static final String MEDICINE = "Amoxicillin";

	@Autowired
	protected FieldCipher cipher;

	private int made = 0;

	/** A verified consultation clinic with one verified doctor. {@code nurse()} of the record is the doctor's sign-in. */
	protected Clinic doctorClinic() throws Exception {
		String owner = newSubject();
		String facility = verifiedFacility(owner, CONSULTATION);
		String doctor = newSubject();
		String professional = submittedProfessional(doctor, "MEDICAL_PRACTITIONER");
		verify(professional);
		affiliate(doctor, facility, owner);
		return new Clinic(owner, facility, doctor, professional);
	}

	/** A started consultation: who is in it and the ids. The doctor's sign-in is {@code clinic().nurse()}. */
	public record Consult(Clinic clinic, String patient, String appointment, String encounter) {
		String doctor() {
			return clinic.nurse();
		}
	}

	protected Consult consult() throws Exception {
		return consult(doctorClinic());
	}

	protected Consult consult(Clinic c) throws Exception {
		String patient = patient();
		long startsIn = 300L + 40L * made++;
		String slot = read(mvc.perform(json(as(post("/api/v1/professionals/me/availability"), c.nurse()),
				publishBody(c.facility(), "CONSULTATION", "FACILITY", in(startsIn), in(startsIn + 30), 30)))
				.andExpect(status().isCreated()), "$[0].id");
		String appointment = booked(patient, slot);
		mvc.perform(json(as(post("/api/v1/appointments/" + appointment + "/decision"), c.nurse()), "{\"decision\":\"ACCEPT\"}"))
				.andExpect(status().isOk());
		startsIn(appointment, 5);
		String encounter = read(start(c.nurse(), appointment).andExpect(status().isCreated()), "$.id");
		return new Consult(c, patient, appointment, encounter);
	}

	protected String reviewer() throws Exception {
		String sub = newSubject();
		grant(sub, Role.CLINICAL_REVIEWER);
		return sub;
	}

	protected static String item(String medicine) {
		return "{\"medicine\":" + jsonString(medicine) + ",\"strength\":\"500 mg\",\"form\":\"capsule\",\"route\":\"ORAL\","
				+ "\"dose\":\"1 capsule\",\"frequency\":\"three times a day\",\"durationDays\":7,\"quantity\":21,"
				+ "\"quantityUnit\":\"capsules\",\"instructions\":\"Take after food.\"}";
	}

	protected static String body(String... items) {
		return "{\"items\":[" + String.join(",", items) + "],\"validForDays\":14,\"confirmsNoControlledMedicine\":true}";
	}

	protected static String standard() {
		return body(item(MEDICINE));
	}

	protected ResultActions issue(String sub, String encounter, String body, String key) throws Exception {
		return mvc.perform(json(as(post("/api/v1/encounters/" + encounter + "/prescriptions"), sub), body).header("Idempotency-Key", key));
	}

	protected ResultActions issue(String sub, String encounter, String body) throws Exception {
		return issue(sub, encounter, body, key());
	}

	protected String issued(Consult v) throws Exception {
		return read(issue(v.doctor(), v.encounter(), standard()).andExpect(status().isCreated()), "$.id");
	}

	protected ResultActions cancel(String sub, String id, String reason) throws Exception {
		return mvc.perform(json(as(post("/api/v1/prescriptions/" + id + "/cancellation"), sub), "{\"reason\":\"" + reason + "\"}"));
	}

	protected ResultActions prescriptions(String sub, String encounter) throws Exception {
		return mvc.perform(as(get("/api/v1/encounters/" + encounter + "/prescriptions"), sub));
	}

	protected ResultActions prescription(String sub, String id) throws Exception {
		return mvc.perform(as(get("/api/v1/prescriptions/" + id), sub));
	}

	protected ResultActions mine(String sub) throws Exception {
		return mvc.perform(as(get("/api/v1/patients/me/prescriptions"), sub));
	}

	protected long count(String encounter) {
		return jdbc.queryForObject("select count(*) from clinical.prescriptions where encounter_id = ?::uuid", Long.class, encounter);
	}

	/**
	 * Writes a prescription directly in the database, issued days ago, to test expiry. The database refuses changing a row,
	 * so an old one has to be inserted. The items are encrypted for that row, as the service would.
	 */
	protected String planted(Consult v, int issuedDaysAgo, int validDays) {
		UUID id = UUID.randomUUID();
		String items = "[{\"medicine\":\"Planted\",\"strength\":\"\",\"form\":\"\",\"route\":\"ORAL\",\"dose\":\"1\","
				+ "\"frequency\":\"daily\",\"durationDays\":3,\"quantity\":3,\"quantityUnit\":\"tablets\",\"instructions\":\"\"}]";
		jdbc.update("insert into clinical.prescriptions (id, encounter_id, patient_id, subject_id, subject_public_id, professional_id, "
				+ "prescriber_name, profession_code, facility_id, item_count, items_enc, issued_at, expires_at) "
				+ "select ?::uuid, p.encounter_id, p.patient_id, p.subject_id, p.subject_public_id, p.professional_id, p.prescriber_name, "
				+ "p.profession_code, p.facility_id, 1, ?, now() - (?::int * interval '1 day'), now() - (?::int * interval '1 day') + (?::int * interval '1 day') "
				+ "from clinical.prescriptions p where p.encounter_id = ?::uuid limit 1", id, cipher.encrypt(items, "prescription|" + id),
				issuedDaysAgo, issuedDaysAgo, validDays, v.encounter());
		return id.toString();
	}
}
