package tz.healthcare.modules.radiology;

import static org.assertj.core.api.Assertions.assertThat;
import static org.springframework.test.web.servlet.request.MockMvcRequestBuilders.get;
import static org.springframework.test.web.servlet.request.MockMvcRequestBuilders.post;
import static org.springframework.test.web.servlet.request.MockMvcRequestBuilders.put;
import static org.springframework.test.web.servlet.result.MockMvcResultMatchers.jsonPath;
import static org.springframework.test.web.servlet.result.MockMvcResultMatchers.status;

import java.sql.Timestamp;
import java.time.Duration;
import java.time.Instant;
import java.time.LocalDate;
import java.util.UUID;

import org.junit.jupiter.api.Test;
import org.springframework.beans.factory.annotation.Autowired;
import org.springframework.test.web.servlet.ResultActions;

import tz.healthcare.modules.radiology.domain.model.ImagingOrder;
import tz.healthcare.modules.radiology.domain.repository.RadiologyRepository;
import tz.healthcare.modules.encounter.EncounterTestBase;
import tz.healthcare.modules.radiology.application.service.RadiologyNotificationRelay;
import tz.healthcare.modules.radiology.application.service.RadiologyService;
import tz.healthcare.shared.security.Role;

/** Referrals, performance, signed reports and who reads them (PHASE7C). */
class RadiologyIT extends EncounterTestBase {

	@Autowired
	private RadiologyService service;

	@Autowired
	private RadiologyNotificationRelay relay;

	@Autowired
	private RadiologyRepository repository;

	private record Centre(String owner, String facility, String radiographer, String radiologist) {
	}

	private record Referral(Centre centre, String doctor, String patient, String encounter, String examination,
			String order) {
	}

	private String reviewerSubject() throws Exception {
		String sub = newSubject();
		grant(sub, Role.CLINICAL_REVIEWER);
		return sub;
	}

	private ResultActions create(String sub) throws Exception {
		return mvc.perform(json(as(post("/api/v1/admin/imaging-examinations"), sub), """
				{"code":"X%s","name":"Chest radiograph","modality":"XRAY"}"""
				.formatted(UUID.randomUUID().toString().substring(0, 8).toUpperCase())));
	}

	private String approvedExamination() throws Exception {
		String id = read(create(reviewerSubject()).andExpect(status().isCreated()), "$.id");
		mvc.perform(as(post("/api/v1/admin/imaging-examinations/" + id + "/approval"), reviewerSubject()))
				.andExpect(status().isOk()).andExpect(jsonPath("$.status").value("ACTIVE"));
		return id;
	}

	private Centre centre() throws Exception {
		String owner = newSubject();
		String facility = read(mvc.perform(json(as(post("/api/v1/facilities"), owner), """
				{"legalName":"Test Imaging %s","facilityType":"DIAGNOSTIC_CENTRE","jurisdiction":"TZ-MAINLAND",
				 "hfrIdentifier":"HFR-%s","addressText":"Plot 3, Test Road, Somewhere","latitude":-6.79,"longitude":39.21,
				 "licence":{"authority":"MoH","licenceType":"Centre licence","licenceNumber":"DC-%s","validTo":"%s"}}"""
				.formatted(UUID.randomUUID().toString().substring(0, 6), UUID.randomUUID().toString().substring(0, 8),
						UUID.randomUUID().toString().substring(0, 6), LocalDate.now().plusYears(1))))
				.andExpect(status().isCreated()), "$.id");
		mvc.perform(json(as(post("/api/v1/admin/facility-verifications/" + facility + "/decision"), officer()),
				"{\"decision\":\"APPROVE\",\"sourceReference\":\"MoH facility register\"}")).andExpect(status().isOk());
		mvc.perform(json(as(put("/api/v1/facilities/" + facility + "/services"), owner),
				"{\"services\":[{\"family\":\"RADIOLOGY\",\"modes\":[\"FACILITY\"]}]}")).andExpect(status().isOk());
		return new Centre(owner, facility, worker("RADIOGRAPHER", facility, owner),
				worker("MEDICAL_PRACTITIONER", facility, owner));
	}

	private String worker(String profession, String facility, String owner) throws Exception {
		String sub = newSubject();
		verify(submittedProfessional(sub, profession));
		affiliate(sub, facility, owner);
		return sub;
	}

	private ResultActions offer(String sub, Centre centre, String examination) throws Exception {
		return mvc.perform(json(as(put("/api/v1/radiology-centres/" + centre.facility() + "/examinations/" + examination),
				sub), "{\"priceTzs\":30000,\"offered\":true}"));
	}

	private Referral referral() throws Exception {
		Centre centre = centre();
		String examination = approvedExamination();
		offer(centre.owner(), centre, examination).andExpect(status().isOk());
		String clinicOwner = newSubject();
		String clinic = verifiedFacility(clinicOwner, "[{\"family\":\"CONSULTATION\",\"modes\":[\"FACILITY\"]}]");
		String doctor = worker("MEDICAL_PRACTITIONER", clinic, clinicOwner);
		String patient = patient();
		String slot = read(mvc.perform(json(as(post("/api/v1/professionals/me/availability"), doctor),
				publishBody(clinic, "CONSULTATION", "FACILITY", in(300), in(330), 30))).andExpect(status().isCreated()),
				"$[0].id");
		String appointment = booked(patient, slot);
		mvc.perform(json(as(post("/api/v1/appointments/" + appointment + "/decision"), doctor), "{\"decision\":\"ACCEPT\"}"))
				.andExpect(status().isOk());
		startsIn(appointment, 5);
		String encounter = read(start(doctor, appointment).andExpect(status().isCreated()), "$.id");
		String order = read(order(doctor, encounter, centre, examination).andExpect(status().isCreated())
				.andExpect(jsonPath("$.status").value("ORDERED")), "$.id");
		return new Referral(centre, doctor, patient, encounter, examination, order);
	}

	private ResultActions order(String sub, String encounter, Centre centre, String examination) throws Exception {
		return mvc.perform(json(as(post("/api/v1/encounters/" + encounter + "/imaging-orders"), sub),
				"{\"facilityId\":\"%s\",\"examinationId\":\"%s\"}".formatted(centre.facility(), examination)));
	}

	private ResultActions perform(String sub, Referral r, boolean screened) throws Exception {
		return mvc.perform(json(as(post("/api/v1/imaging-orders/" + r.order() + "/performance"), sub),
				"{\"confirmsSafetyScreening\":" + screened + "}"));
	}

	private void performed(Referral r) throws Exception {
		perform(r.centre().radiographer(), r, true).andExpect(status().isOk());
	}

	private ResultActions report(String sub, Referral r, String studyId, String findings, boolean critical, String reason)
			throws Exception {
		return mvc.perform(json(as(post("/api/v1/imaging-orders/" + r.order() + "/reports"), sub),
				"{\"studyId\":\"" + studyId + "\",\"findings\":\"" + findings + "\",\"conclusion\":\"See findings.\","
						+ "\"critical\":" + critical
						+ (reason == null ? "" : ",\"correctionReason\":\"" + reason + "\"") + "}"));
	}

	private ResultActions mine(String patient) throws Exception {
		return mvc.perform(as(get("/api/v1/patients/me/imaging-orders"), patient));
	}

	private ResultActions queue(String sub, Centre centre) throws Exception {
		return mvc.perform(as(get("/api/v1/radiology-centres/" + centre.facility() + "/orders"), sub));
	}

	@Test
	void aReportIsWrittenByTheCentresDoctorAfterTheExamination() throws Exception {
		Referral r = referral();
		Centre c = r.centre();
		report(c.radiologist(), r, "ST-1", "Clear lung fields.", false, null).andExpect(status().isUnprocessableEntity());
		mvc.perform(json(as(post("/api/v1/imaging-orders/" + r.order() + "/schedule"), c.radiographer()),
				"{\"scheduledFor\":\"" + in(60) + "\"}")).andExpect(status().isOk())
				.andExpect(jsonPath("$.status").value("SCHEDULED"));
		perform(c.radiographer(), r, false).andExpect(status().isUnprocessableEntity());
		perform(c.radiologist(), r, true).andExpect(status().isForbidden());
		performed(r);
		report(c.radiographer(), r, "ST-1", "Clear lung fields.", false, null).andExpect(status().isForbidden());
		report(c.radiologist(), r, "ST-1", "Clear lung fields.", false, null).andExpect(status().isCreated());

		mine(r.patient()).andExpect(jsonPath("$.items[0].status").value("REPORTED"))
				.andExpect(jsonPath("$.items[0].report.content.findings").value("Clear lung fields."));
		queue(c.radiographer(), c).andExpect(status().isOk()).andExpect(jsonPath("$.items[0].report").doesNotExist());
		queue(c.radiologist(), c).andExpect(jsonPath("$.items[0].report.content.studyId").value("ST-1"))
				.andExpect(jsonPath("$.items[0].patientName").doesNotExist());
		assertThat(jdbc.queryForObject("select content_enc from radiology.reports where order_id = ?::uuid", String.class,
				r.order())).doesNotContain("lung").doesNotContain("ST-1");
	}

	@Test
	void aCriticalReportWaitsForTheReferrer_andACorrectionNeedsAReason() throws Exception {
		Referral r = referral();
		performed(r);
		report(r.centre().radiologist(), r, "ST-2", "Urgent finding.", true, null).andExpect(status().isCreated());

		mine(r.patient()).andExpect(jsonPath("$.items[0].status").value("PERFORMED"))
				.andExpect(jsonPath("$.items[0].report").doesNotExist());
		String path = "/api/v1/imaging-orders/" + r.order() + "/acknowledgement";
		mvc.perform(json(as(post(path), r.centre().radiologist()), "{\"version\":1}")).andExpect(status().isNotFound());
		mvc.perform(json(as(post(path), r.doctor()), "{\"version\":1}")).andExpect(status().isOk())
				.andExpect(jsonPath("$.report.acknowledged").value(true));
		mine(r.patient()).andExpect(jsonPath("$.items[0].report.content.findings").value("Urgent finding."));

		report(r.centre().radiologist(), r, "ST-2", "Revised.", false, null).andExpect(status().isUnprocessableEntity());
		report(r.centre().radiologist(), r, "ST-2", "Revised.", false, "FURTHER_REVIEW").andExpect(status().isCreated());
		mine(r.patient()).andExpect(jsonPath("$.items[0].report.version").value(2))
				.andExpect(jsonPath("$.items[0].report.content.findings").value("Revised."));
	}

	private int told(String subject, String kind, String order) {
		return jdbc.queryForObject("select count(*) from notifications.inbox i join identity.users u on u.id = i.user_id "
				+ "where u.keycloak_subject = ? and i.kind = ? and i.subject_id = ?::uuid", Integer.class, subject, kind, order);
	}

	private void deliverAll() {
		while (relay.deliverPending() > 0) {
			// until the outbox is empty
		}
	}

	@Test
	void aCriticalReportIsAnnouncedToTheClinicianAloneAndEscalatedUntilAcknowledged() throws Exception {
		Referral r = referral();
		performed(r);
		report(r.centre().radiologist(), r, "ST-9", "Urgent finding.", true, null).andExpect(status().isCreated());
		deliverAll();
		assertThat(told(r.doctor(), "IMAGING_RESULT_CRITICAL", r.order())).isEqualTo(1);
		assertThat(told(r.patient(), "IMAGING_RESULT_READY", r.order())).isZero();
		mvc.perform(as(get("/api/v1/professionals/me/critical-imaging-reports"), r.doctor())).andExpect(status().isOk())
				.andExpect(jsonPath("$.items[0].id").value(r.order()));
		mvc.perform(as(get("/api/v1/professionals/me/critical-imaging-reports"), r.centre().radiographer()))
				.andExpect(status().isForbidden());

		Instant later = Instant.now().plus(Duration.ofMinutes(31));
		service.escalateOverdue(later);
		service.escalateOverdue(later);
		deliverAll();
		assertThat(told(r.centre().radiologist(), "IMAGING_CRITICAL_UNACKNOWLEDGED", r.order())).isEqualTo(1);

		mvc.perform(json(as(post("/api/v1/imaging-orders/" + r.order() + "/acknowledgement"), r.doctor()),
				"{\"version\":1}")).andExpect(status().isOk());
		service.escalateOverdue(later.plus(Duration.ofDays(1)));
		deliverAll();
		assertThat(told(r.centre().radiologist(), "IMAGING_CRITICAL_UNACKNOWLEDGED", r.order())).isEqualTo(1);
		assertThat(told(r.patient(), "IMAGING_RESULT_READY", r.order())).isEqualTo(1);
	}

	@Test
	void nobodyElseSeesOrTouchesTheReferral_andNoWebAddressIsStored() throws Exception {
		Referral r = referral();
		Referral other = referral();
		String order = "/api/v1/imaging-orders/" + r.order();

		mine(other.patient()).andExpect(jsonPath("$.items.length()").value(1))
				.andExpect(jsonPath("$.items[0].id").value(other.order()));
		for (String who : new String[] { other.patient(), other.doctor(), other.centre().radiologist() }) {
			mvc.perform(as(get("/api/v1/encounters/" + r.encounter() + "/imaging-orders"), who))
					.andExpect(status().isNotFound());
		}
		queue(other.centre().radiographer(), r.centre()).andExpect(status().isNotFound());
		queue(r.centre().owner(), r.centre()).andExpect(status().isForbidden());
		perform(other.centre().radiographer(), r, true).andExpect(status().isNotFound());
		perform(r.patient(), r, true).andExpect(status().isForbidden());
		mvc.perform(as(post(order + "/cancellation"), other.doctor())).andExpect(status().isNotFound());
		order(other.doctor(), r.encounter(), r.centre(), r.examination()).andExpect(status().isNotFound());
		offer(other.centre().owner(), r.centre(), r.examination()).andExpect(status().isNotFound());

		performed(r);
		report(other.centre().radiologist(), r, "ST-3", "Text.", false, null).andExpect(status().isNotFound());
		report(r.centre().radiologist(), r, "https://pacs.example/st", "Text.", false, null)
				.andExpect(status().isUnprocessableEntity());
		report(r.centre().radiologist(), r, "ST-3", "<script>x</script>", false, null)
				.andExpect(status().isUnprocessableEntity());
		mvc.perform(as(post(order + "/cancellation"), r.doctor())).andExpect(status().isUnprocessableEntity());
	}

	@Test
	void theCriticalWorkListIsCompleteAndLongestWaitingFirst() throws Exception {
		UUID examination = UUID.fromString(approvedExamination());
		UUID doctor = UUID.randomUUID();
		Instant base = Instant.now().minus(Duration.ofDays(1));
		// 51 referrals, reported in an order unrelated to the order they were asked for in.
		UUID[] byWait = new UUID[51];
		for (int i = 0; i < 51; i++) {
			int wait = (i * 7) % 51;
			byWait[wait] = UUID.randomUUID();
			criticalReferral(byWait[wait], doctor, examination, base.plusSeconds(i), base.plusSeconds(3600 + wait));
		}

		assertThat(repository.awaitingAcknowledgement(doctor)).extracting(ImagingOrder::id).containsExactly(byWait);
	}

	private void criticalReferral(UUID order, UUID doctor, UUID examination, Instant asked, Instant reported) {
		jdbc.update("""
				insert into radiology.orders (id, encounter_id, patient_id, subject_id, patient_public_id, facility_id,
				examination_id, ordered_by, professional_id, clinician_name, created_at)
				values (?, ?, ?, ?, 'P', ?, ?, ?, ?, 'C', ?)""", order, UUID.randomUUID(), UUID.randomUUID(),
				UUID.randomUUID(), UUID.randomUUID(), examination, doctor, UUID.randomUUID(), Timestamp.from(asked));
		jdbc.update("insert into radiology.performances (order_id, performed_by, performed_at) values (?, ?, ?)", order,
				UUID.randomUUID(), Timestamp.from(reported));
		jdbc.update("""
				insert into radiology.reports (order_id, version, content_enc, critical, reported_by, reporter_name,
				reported_at) values (?, 1, 'x', true, ?, 'R', ?)""", order, UUID.randomUUID(), Timestamp.from(reported));
	}

	@Test
	void theCriticalWorkListRecordsWhoseReportsItShowed() throws Exception {
		Referral first = referral();
		String again = read(order(first.doctor(), first.encounter(), first.centre(), first.examination())
				.andExpect(status().isCreated()), "$.id");
		Referral second = new Referral(first.centre(), first.doctor(), first.patient(), first.encounter(),
				first.examination(), again);
		for (Referral r : new Referral[] { first, second }) {
			performed(r);
			report(r.centre().radiologist(), r, r.order().substring(0, 8), "Urgent finding.", true, null)
					.andExpect(status().isCreated());
		}
		String other = referral().doctor();

		criticalList(other).andExpect(status().isOk()).andExpect(jsonPath("$.items.length()").value(0));
		assertThat(shownOnWorkList(other, first.encounter())).isZero();

		criticalList(first.doctor()).andExpect(status().isOk()).andExpect(jsonPath("$.items.length()").value(2));
		// Two referrals of one consultation: the consultation is recorded once.
		assertThat(shownOnWorkList(first.doctor(), first.encounter())).isEqualTo(1);
	}

	private ResultActions criticalList(String sub) throws Exception {
		return mvc.perform(as(get("/api/v1/professionals/me/critical-imaging-reports"), sub));
	}

	/** Audit entries saying this doctor was shown this consultation's reports on the work list. */
	private long shownOnWorkList(String doctor, String encounter) throws Exception {
		Long n = jdbc.queryForObject("""
				select count(*) from audit.audit_events where action = 'IMAGING_REPORTS_READ' and actor_user_id = ?
				and resource_type = 'encounter' and resource_id = ? and details like '%CRITICAL_LIST%'""", Long.class,
				userId(doctor), encounter);
		return n == null ? 0 : n;
	}

	@Test
	void theCriticalWorkListShowsTheLongestWaitingFirst() throws Exception {
		Referral first = referral();
		Referral second = again(first);
		Referral third = again(first);
		for (Referral r : new Referral[] { first, second, third }) {
			performed(r);
		}
		// Reported in another order than they were asked for.
		for (Referral r : new Referral[] { second, third, first }) {
			report(r.centre().radiologist(), r, r.order().substring(0, 8), "Urgent finding.", true, null)
					.andExpect(status().isCreated());
		}

		criticalList(first.doctor()).andExpect(status().isOk())
				.andExpect(jsonPath("$.items[0].id").value(second.order()))
				.andExpect(jsonPath("$.items[1].id").value(third.order()))
				.andExpect(jsonPath("$.items[2].id").value(first.order()));
	}

	@Test
	void finishedReferralsNeverPushWaitingWorkOffTheQueue() throws Exception {
		Referral waiting = referral();
		Referral finished = again(waiting);
		performed(finished);
		report(finished.centre().radiologist(), finished, "ST-DONE", "Clear.", false, null).andExpect(status().isCreated());
		Referral urgent = again(waiting);
		performed(urgent);
		report(urgent.centre().radiologist(), urgent, "ST-URGENT", "Urgent finding.", true, null)
				.andExpect(status().isCreated());
		Referral newer = again(waiting);

		// Work still to do first, newest first (an unacknowledged critical report has someone to be telephoned);
		// finished referrals after it.
		queue(waiting.centre().radiographer(), waiting.centre()).andExpect(status().isOk())
				.andExpect(jsonPath("$.items[0].id").value(newer.order()))
				.andExpect(jsonPath("$.items[1].id").value(urgent.order()))
				.andExpect(jsonPath("$.items[2].id").value(waiting.order()))
				.andExpect(jsonPath("$.items[3].id").value(finished.order()));
		// Room for work still to do is its own: the finished referral takes none of it.
		assertThat(repository.workQueue(UUID.fromString(waiting.centre().facility()), 3, 0)).extracting(ImagingOrder::id)
				.containsExactly(UUID.fromString(newer.order()), UUID.fromString(urgent.order()),
						UUID.fromString(waiting.order()));
	}

	/** Another referral for the same examination on the same consultation. */
	private Referral again(Referral r) throws Exception {
		String order = read(order(r.doctor(), r.encounter(), r.centre(), r.examination()).andExpect(status().isCreated()),
				"$.id");
		return new Referral(r.centre(), r.doctor(), r.patient(), r.encounter(), r.examination(), order);
	}

	@Test
	void staffSeeOnlyTheCentresTheyWorkAt() throws Exception {
		Centre centre = centre();
		centre();

		for (String who : new String[] { centre.radiographer(), centre.radiologist() }) {
			mvc.perform(as(get("/api/v1/radiology-centres/mine"), who)).andExpect(status().isOk())
					.andExpect(jsonPath("$.items.length()").value(1))
					.andExpect(jsonPath("$.items[0].facilityId").value(centre.facility()));
		}
		mvc.perform(as(get("/api/v1/radiology-centres/mine"), centre.owner())).andExpect(status().isForbidden());
		mvc.perform(get("/api/v1/radiology-centres/mine")).andExpect(status().isUnauthorized());
	}

	@Test
	void theExaminationListNeedsTwoReviewers_andOnlyOfferedOnesAreOrdered() throws Exception {
		Referral r = referral();
		String author = reviewerSubject();
		String draft = read(create(author).andExpect(status().isCreated()), "$.id");
		mvc.perform(as(post("/api/v1/admin/imaging-examinations/" + draft + "/approval"), author))
				.andExpect(status().isForbidden());
		create(r.centre().owner()).andExpect(status().isForbidden());
		offer(r.centre().owner(), r.centre(), draft).andExpect(status().isUnprocessableEntity());
		order(r.doctor(), r.encounter(), r.centre(), approvedExamination()).andExpect(status().isUnprocessableEntity());
	}
}
