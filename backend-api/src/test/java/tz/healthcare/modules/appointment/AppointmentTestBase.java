package tz.healthcare.modules.appointment;

import static org.springframework.test.web.servlet.request.MockMvcRequestBuilders.post;
import static org.springframework.test.web.servlet.request.MockMvcRequestBuilders.put;
import static org.springframework.test.web.servlet.result.MockMvcResultMatchers.status;

import java.time.Instant;
import java.time.LocalDate;
import java.time.temporal.ChronoUnit;
import java.util.UUID;

import org.springframework.test.web.servlet.ResultActions;

import tz.healthcare.IntegrationTestBase;
import tz.healthcare.shared.security.Role;

/** Shared set-up for the appointment tests: a verified clinic, a verified affiliated nurse, patients and slots. */
abstract class AppointmentTestBase extends IntegrationTestBase {

	/** A verified clinic that offers nursing at the facility and by home visit, and a verified nurse approved there. */
	record Clinic(String owner, String facility, String nurse, String professional) {
	}

	protected String officer() throws Exception {
		String sub = newSubject();
		grant(sub, Role.VERIFICATION_OFFICER);
		return sub;
	}

	protected String verifiedFacility(String owner, String services) throws Exception {
		String id = read(mvc.perform(json(as(post("/api/v1/facilities"), owner), """
				{"legalName":"Booking Clinic %s","facilityType":"CLINIC","jurisdiction":"TZ-MAINLAND",
				 "hfrIdentifier":"HFR-%s","addressText":"Plot 9, Test Road, Somewhere",
				 "latitude":-6.79,"longitude":39.21,
				 "licence":{"authority":"MoH","licenceType":"Clinic licence","licenceNumber":"L-%s","validTo":"%s"}}"""
				.formatted(UUID.randomUUID().toString().substring(0, 6), UUID.randomUUID().toString().substring(0, 8),
						UUID.randomUUID().toString().substring(0, 6), LocalDate.now().plusYears(1))))
				.andExpect(status().isCreated()), "$.id");
		mvc.perform(json(as(post("/api/v1/admin/facility-verifications/" + id + "/decision"), officer()),
				"{\"decision\":\"APPROVE\",\"sourceReference\":\"MoH facility register entry\"}")).andExpect(status().isOk());
		mvc.perform(json(as(put("/api/v1/facilities/" + id + "/services"), owner), "{\"services\":" + services + "}"))
				.andExpect(status().isOk());
		return id;
	}

	protected static final String NURSING = "[{\"family\":\"NURSING\",\"modes\":[\"FACILITY\",\"HOME_VISIT\"]}]";

	protected String submittedProfessional(String sub, String profession) throws Exception {
		String lookup = read(mvc.perform(json(as(post("/api/v1/professional-registry/lookups"), sub), """
				{"profession":"%s","jurisdiction":"TZ-MAINLAND","registrationNumber":"TNMC/%d"}"""
				.formatted(profession, 100000 + (int) (Math.random() * 899999)))).andExpect(status().isCreated()), "$.lookupId");
		return read(mvc.perform(json(as(post("/api/v1/professionals/submissions"), sub),
				"{\"lookupId\":\"%s\",\"displayName\":\"Neema Kimaro\"}".formatted(lookup))).andExpect(status().isCreated()), "$.id");
	}

	protected void verify(String professional) throws Exception {
		mvc.perform(json(as(post("/api/v1/admin/professional-verifications/" + professional + "/decision"), officer()), """
				{"decision":"APPROVE","sourceReference":"TNMC online register, checked by phone","licenceValidTo":"%s"}"""
				.formatted(LocalDate.now().plusYears(1))));
	}

	protected void affiliate(String sub, String facility, String owner) throws Exception {
		String affiliation = read(mvc.perform(json(as(post("/api/v1/facilities/" + facility + "/affiliations"), sub),
				"{\"roleAtFacility\":\"Nurse\",\"department\":\"Maternity\",\"startDate\":\"" + LocalDate.now().minusMonths(3)
						+ "\",\"workArrangement\":\"EMPLOYEE\",\"current\":true}")).andExpect(status().isCreated()), "$.id");
		mvc.perform(json(as(post("/api/v1/facilities/" + facility + "/affiliations/" + affiliation + "/decision"), owner),
				"{\"decision\":\"APPROVE\"}")).andExpect(status().isOk());
	}

	protected Clinic clinic() throws Exception {
		String owner = newSubject();
		String facility = verifiedFacility(owner, NURSING);
		String nurse = newSubject();
		String professional = submittedProfessional(nurse, "NURSE");
		verify(professional);
		affiliate(nurse, facility, owner);
		return new Clinic(owner, facility, nurse, professional);
	}

	/** A signed-in person with a patient profile. */
	protected String patient() throws Exception {
		String sub = newSubject();
		mvc.perform(json(as(post("/api/v1/patients/me"), sub), """
				{"legalName":"Asha Mwakyusa","dateOfBirth":"1990-05-01","phone":"+255%d","preferredLanguage":"sw",
				 "privacyNoticeVersion":"test-1"}""".formatted(700000000L + (long) (Math.random() * 99999999))))
				.andExpect(status().isCreated());
		return sub;
	}

	protected String dependantOf(String guardian) throws Exception {
		return read(mvc.perform(json(as(post("/api/v1/patients/me/dependants"), guardian),
				"{\"legalName\":\"Zawadi Mwakyusa\",\"dateOfBirth\":\"" + LocalDate.now().minusYears(5)
						+ "\",\"relationship\":\"CHILD\"}")).andExpect(status().isCreated()), "$.id");
	}

	/** An ISO instant this many minutes from now (whole seconds), as a client would send it. */
	protected static String in(long minutes) {
		return Instant.now().truncatedTo(ChronoUnit.SECONDS).plus(minutes, ChronoUnit.MINUTES).toString();
	}

	protected static String publishBody(String facility, String family, String mode, String starts, String ends, int minutes) {
		return "{\"facilityId\":\"%s\",\"family\":\"%s\",\"mode\":\"%s\",\"startsAt\":\"%s\",\"endsAt\":\"%s\",\"slotMinutes\":%d}"
				.formatted(facility, family, mode, starts, ends, minutes);
	}

	protected ResultActions publish(String sub, String facility, long startMinutes, int slots, int slotMinutes) throws Exception {
		return mvc.perform(json(as(post("/api/v1/professionals/me/availability"), sub),
				publishBody(facility, "NURSING", "FACILITY", in(startMinutes), in(startMinutes + (long) slots * slotMinutes),
						slotMinutes)));
	}

	/** Publishes one 30-minute slot starting this many minutes from now and returns its id. */
	protected String oneSlot(Clinic c, long startMinutes) throws Exception {
		return read(publish(c.nurse(), c.facility(), startMinutes, 1, 30).andExpect(status().isCreated()), "$[0].id");
	}

	protected ResultActions book(String patientSub, String slotId, String key) throws Exception {
		return mvc.perform(json(as(post("/api/v1/appointments"), patientSub), "{\"slotId\":\"" + slotId + "\"}")
				.header("Idempotency-Key", key));
	}

	protected static String key() {
		return UUID.randomUUID().toString();
	}

	protected String booked(String patientSub, String slotId) throws Exception {
		return read(book(patientSub, slotId, key()).andExpect(status().isCreated()), "$.id");
	}
}
