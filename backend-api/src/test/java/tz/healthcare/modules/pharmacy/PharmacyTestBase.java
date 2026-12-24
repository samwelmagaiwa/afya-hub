package tz.healthcare.modules.pharmacy;

import static org.springframework.test.web.servlet.request.MockMvcRequestBuilders.get;
import static org.springframework.test.web.servlet.request.MockMvcRequestBuilders.post;
import static org.springframework.test.web.servlet.request.MockMvcRequestBuilders.put;
import static org.springframework.test.web.servlet.result.MockMvcResultMatchers.status;

import java.time.LocalDate;
import java.util.UUID;

import org.springframework.test.web.servlet.ResultActions;

import tz.healthcare.modules.encounter.EncounterTestBase;

/**
 * Set-up for the pharmacy tests: a doctor at a consultation clinic who issues a prescription, a verified pharmacy with a
 * verified pharmacist, and the calls.
 */
abstract class PharmacyTestBase extends EncounterTestBase {

	protected static final String CONSULTATION = "[{\"family\":\"CONSULTATION\",\"modes\":[\"FACILITY\"]}]";
	protected static final String PHARMACY = "[{\"family\":\"PHARMACY\",\"modes\":[\"FACILITY\"]}]";
	protected static final String MEDICINE = "Amoxicillin";
	protected static final int PRESCRIBED = 21;

	private int made = 0;

	protected record Counter(String owner, String facility, String pharmacist, String professional) {
	}

	protected record Script(String patient, String doctor, String encounter, String prescription) {
	}

	protected Counter counter() throws Exception {
		String owner = newSubject();
		String facility = verifiedPharmacy(owner);
		String pharmacist = newSubject();
		String professional = submittedProfessional(pharmacist, "PHARMACIST");
		verify(professional);
		affiliate(pharmacist, facility, owner);
		return new Counter(owner, facility, pharmacist, professional);
	}

	protected String verifiedPharmacy(String owner) throws Exception {
		String id = read(mvc.perform(json(as(post("/api/v1/facilities"), owner), """
				{"legalName":"Test Pharmacy %s","facilityType":"PHARMACY","jurisdiction":"TZ-MAINLAND",
				 "hfrIdentifier":"HFR-%s","addressText":"Plot 3, Test Road, Somewhere",
				 "latitude":-6.79,"longitude":39.21,
				 "licence":{"authority":"Pharmacy Council","licenceType":"Premises licence","licenceNumber":"P-%s","validTo":"%s"}}"""
				.formatted(UUID.randomUUID().toString().substring(0, 6), UUID.randomUUID().toString().substring(0, 8),
						UUID.randomUUID().toString().substring(0, 6), LocalDate.now().plusYears(1))))
				.andExpect(status().isCreated()), "$.id");
		mvc.perform(json(as(post("/api/v1/admin/facility-verifications/" + id + "/decision"), officer()),
				"{\"decision\":\"APPROVE\",\"sourceReference\":\"Pharmacy Council premises register\"}")).andExpect(status().isOk());
		mvc.perform(json(as(put("/api/v1/facilities/" + id + "/services"), owner), "{\"services\":" + PHARMACY + "}"))
				.andExpect(status().isOk());
		return id;
	}

	/** A prescription of {@value #PRESCRIBED} capsules, issued in a real consultation. */
	protected Script script() throws Exception {
		return script(patient());
	}

	protected Script script(String patient) throws Exception {
		return script(patient, null);
	}

	/** {@code dependant} is null when the visit is for the patient themselves. */
	protected Script script(String patient, String dependant) throws Exception {
		String owner = newSubject();
		String facility = verifiedFacility(owner, CONSULTATION);
		String doctor = newSubject();
		verify(submittedProfessional(doctor, "MEDICAL_PRACTITIONER"));
		affiliate(doctor, facility, owner);
		long startsIn = 300L + 40L * made++;
		String slot = read(mvc.perform(json(as(post("/api/v1/professionals/me/availability"), doctor),
				publishBody(facility, "CONSULTATION", "FACILITY", in(startsIn), in(startsIn + 30), 30)))
				.andExpect(status().isCreated()), "$[0].id");
		String appointment = dependant == null ? booked(patient, slot)
				: read(mvc.perform(json(as(post("/api/v1/appointments"), patient),
						"{\"slotId\":\"" + slot + "\",\"dependantId\":\"" + dependant + "\"}").header("Idempotency-Key", key()))
						.andExpect(status().isCreated()), "$.id");
		mvc.perform(json(as(post("/api/v1/appointments/" + appointment + "/decision"), doctor), "{\"decision\":\"ACCEPT\"}"))
				.andExpect(status().isOk());
		startsIn(appointment, 5);
		String encounter = read(start(doctor, appointment).andExpect(status().isCreated()), "$.id");
		String prescription = read(mvc.perform(json(as(post("/api/v1/encounters/" + encounter + "/prescriptions"), doctor), """
				{"items":[{"medicine":"%s","strength":"500 mg","form":"capsule","route":"ORAL","dose":"1 capsule",
				 "frequency":"three times a day","durationDays":7,"quantity":%d,"quantityUnit":"capsules",
				 "instructions":"Take after food."}],"validForDays":14,"confirmsNoControlledMedicine":true}"""
				.formatted(MEDICINE, PRESCRIBED)).header("Idempotency-Key", key())).andExpect(status().isCreated()), "$.id");
		return new Script(patient, doctor, encounter, prescription);
	}

	protected ResultActions share(String sub, String prescription, String facility) throws Exception {
		return mvc.perform(json(as(post("/api/v1/pharmacy-shares"), sub),
				"{\"prescriptionId\":\"" + prescription + "\",\"facilityId\":\"" + facility + "\"}"));
	}

	protected String shared(Script s, Counter c) throws Exception {
		return read(share(s.patient(), s.prescription(), c.facility()).andExpect(status().isCreated()), "$.id");
	}

	protected static String line(int number, int quantity, String batch, LocalDate expiry) {
		return "{\"line\":" + number + ",\"quantity\":" + quantity + ",\"batchNumber\":" + jsonString(batch)
				+ ",\"expiryDate\":\"" + expiry + "\"}";
	}

	protected static String dispensing(String... lines) {
		return "{\"lines\":[" + String.join(",", lines) + "],\"counselled\":true,\"confirmsPrescriptionReviewed\":true}";
	}

	protected static String give(int quantity) {
		return dispensing(line(1, quantity, "BN-2041/A", LocalDate.now().plusMonths(8)));
	}

	protected ResultActions dispense(String sub, String share, String body, String key) throws Exception {
		return mvc.perform(json(as(post("/api/v1/pharmacy-shares/" + share + "/dispensings"), sub), body)
				.header("Idempotency-Key", key));
	}

	protected ResultActions dispense(String sub, String share, String body) throws Exception {
		return dispense(sub, share, body, key());
	}

	protected ResultActions openShare(String sub, String share) throws Exception {
		return mvc.perform(as(get("/api/v1/pharmacy-shares/" + share), sub));
	}

	protected ResultActions queue(String sub, String facility) throws Exception {
		return mvc.perform(as(get("/api/v1/pharmacies/" + facility + "/prescription-shares"), sub));
	}

	protected ResultActions myShares(String sub) throws Exception {
		return mvc.perform(as(get("/api/v1/patients/me/pharmacy-shares"), sub));
	}

	protected ResultActions revoke(String sub, String share) throws Exception {
		return mvc.perform(as(post("/api/v1/pharmacy-shares/" + share + "/revocation"), sub));
	}

	protected ResultActions reject(String sub, String share, String reason) throws Exception {
		return mvc.perform(json(as(post("/api/v1/pharmacy-shares/" + share + "/rejection"), sub),
				"{\"reason\":" + jsonString(reason) + "}"));
	}

	protected long dispensings(String prescription) {
		return jdbc.queryForObject("select count(*) from pharmacy.dispensings where prescription_id = ?::uuid", Long.class,
				prescription);
	}
}
