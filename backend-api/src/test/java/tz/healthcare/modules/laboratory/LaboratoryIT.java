package tz.healthcare.modules.laboratory;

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

import tz.healthcare.modules.laboratory.domain.model.LabOrder;
import tz.healthcare.modules.laboratory.domain.repository.LaboratoryRepository;
import tz.healthcare.modules.encounter.EncounterTestBase;
import tz.healthcare.modules.laboratory.application.service.LaboratoryNotificationRelay;
import tz.healthcare.modules.laboratory.application.service.LaboratoryService;
import tz.healthcare.shared.security.Role;

/** Referrals, specimens, two-person authorisation and who reads a result (PHASE7B). */
class LaboratoryIT extends EncounterTestBase {

	@Autowired
	private LaboratoryService service;

	@Autowired
	private LaboratoryNotificationRelay relay;

	@Autowired
	private LaboratoryRepository repository;

	private record Lab(String owner, String facility, String technician, String practitioner) {
	}

	private record Referral(Lab lab, String doctor, String patient, String encounter, String test, String order) {
	}

	private String reviewerSubject() throws Exception {
		String sub = newSubject();
		grant(sub, Role.CLINICAL_REVIEWER);
		return sub;
	}

	private String approvedTest() throws Exception {
		String id = read(create(reviewerSubject()).andExpect(status().isCreated()), "$.id");
		mvc.perform(as(post("/api/v1/admin/lab-tests/" + id + "/approval"), reviewerSubject())).andExpect(status().isOk())
				.andExpect(jsonPath("$.status").value("ACTIVE"));
		return id;
	}

	private ResultActions create(String sub) throws Exception {
		return mvc.perform(json(as(post("/api/v1/admin/lab-tests"), sub), """
				{"code":"T%s","name":"Test panel","specimenType":"Venous blood","preparation":"Fast for 8 hours."}"""
				.formatted(UUID.randomUUID().toString().substring(0, 8).toUpperCase())));
	}

	private Lab lab() throws Exception {
		String owner = newSubject();
		String facility = read(mvc.perform(json(as(post("/api/v1/facilities"), owner), """
				{"legalName":"Test Laboratory %s","facilityType":"LABORATORY","jurisdiction":"TZ-MAINLAND",
				 "hfrIdentifier":"HFR-%s","addressText":"Plot 2, Test Road, Somewhere","latitude":-6.79,"longitude":39.21,
				 "licence":{"authority":"MoH","licenceType":"Laboratory licence","licenceNumber":"LB-%s","validTo":"%s"}}"""
				.formatted(UUID.randomUUID().toString().substring(0, 6), UUID.randomUUID().toString().substring(0, 8),
						UUID.randomUUID().toString().substring(0, 6), LocalDate.now().plusYears(1))))
				.andExpect(status().isCreated()), "$.id");
		mvc.perform(json(as(post("/api/v1/admin/facility-verifications/" + facility + "/decision"), officer()),
				"{\"decision\":\"APPROVE\",\"sourceReference\":\"MoH facility register\"}")).andExpect(status().isOk());
		mvc.perform(json(as(put("/api/v1/facilities/" + facility + "/services"), owner),
				"{\"services\":[{\"family\":\"LABORATORY\",\"modes\":[\"FACILITY\"]}]}")).andExpect(status().isOk());
		return new Lab(owner, facility, worker("LABORATORY_TECHNICIAN", facility, owner),
				worker("LABORATORY_PRACTITIONER", facility, owner));
	}

	private String worker(String profession, String facility, String owner) throws Exception {
		String sub = newSubject();
		verify(submittedProfessional(sub, profession));
		affiliate(sub, facility, owner);
		return sub;
	}

	private ResultActions offer(String sub, Lab lab, String test) throws Exception {
		return mvc.perform(json(as(put("/api/v1/laboratories/" + lab.facility() + "/tests/" + test), sub),
				"{\"priceTzs\":15000,\"offered\":true}"));
	}

	private Referral referral() throws Exception {
		Lab lab = lab();
		String test = approvedTest();
		offer(lab.owner(), lab, test).andExpect(status().isOk());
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
		String order = read(order(doctor, encounter, lab, test).andExpect(status().isCreated())
				.andExpect(jsonPath("$.status").value("ORDERED")), "$.id");
		return new Referral(lab, doctor, patient, encounter, test, order);
	}

	private ResultActions order(String sub, String encounter, Lab lab, String test) throws Exception {
		return mvc.perform(json(as(post("/api/v1/encounters/" + encounter + "/lab-orders"), sub),
				"{\"facilityId\":\"%s\",\"testIds\":[\"%s\"]}".formatted(lab.facility(), test)));
	}

	private String collected(Referral r) throws Exception {
		return read(mvc.perform(as(post("/api/v1/lab-orders/" + r.order() + "/specimens"), r.lab().technician()))
				.andExpect(status().isCreated()), "$.specimens[-1:].id").replaceAll("[\\[\\]\"]", "");
	}

	private void received(Referral r) throws Exception {
		mvc.perform(as(post("/api/v1/lab-specimens/" + collected(r) + "/receipt"), r.lab().technician()))
				.andExpect(status().isOk());
	}

	private ResultActions enter(String sub, Referral r, String value, String reason) throws Exception {
		return mvc.perform(json(as(post("/api/v1/lab-orders/" + r.order() + "/results/" + r.test()), sub),
				"{\"values\":[{\"analyte\":\"Haemoglobin\",\"value\":\"" + value
						+ "\",\"unit\":\"g/dL\",\"referenceRange\":\"<13\"}]"
						+ (reason == null ? "" : ",\"correctionReason\":\"" + reason + "\"") + "}"));
	}

	private ResultActions authorise(String sub, Referral r, int version, boolean critical) throws Exception {
		return mvc.perform(json(as(post("/api/v1/lab-orders/" + r.order() + "/results/" + r.test() + "/authorisation"), sub),
				"{\"version\":" + version + ",\"critical\":" + critical + "}"));
	}

	private ResultActions mine(String patient) throws Exception {
		return mvc.perform(as(get("/api/v1/patients/me/lab-orders"), patient));
	}

	private ResultActions clinician(Referral r) throws Exception {
		return mvc.perform(as(get("/api/v1/encounters/" + r.encounter() + "/lab-orders"), r.doctor()));
	}

	@Test
	void aResultIsReleasedOnlyAfterASecondPersonAuthorisesIt() throws Exception {
		Referral r = referral();
		mvc.perform(as(get("/api/v1/laboratories/" + r.lab().facility() + "/orders"), r.lab().technician()))
				.andExpect(status().isOk()).andExpect(jsonPath("$.items[0].patientId").exists())
				.andExpect(jsonPath("$.items[0].patientName").doesNotExist());
		received(r);
		enter(r.lab().technician(), r, "11.2", null).andExpect(status().isCreated())
				.andExpect(jsonPath("$.tests[0].result.authorised").value(false));

		mine(r.patient()).andExpect(jsonPath("$.items[0].tests[0].result").doesNotExist());
		clinician(r).andExpect(jsonPath("$.items[0].tests[0].result").doesNotExist());
		authorise(r.lab().technician(), r, 1, false).andExpect(status().isForbidden());
		authorise(r.lab().practitioner(), r, 1, false).andExpect(status().isOk());

		mine(r.patient()).andExpect(jsonPath("$.items[0].status").value("COMPLETED"))
				.andExpect(jsonPath("$.items[0].tests[0].result.values[0].value").value("11.2"));
		clinician(r).andExpect(jsonPath("$.items[0].tests[0].result.values[0].referenceRange").value("<13"));
		assertThat(jdbc.queryForObject("select values_enc from laboratory.results where order_id = ?::uuid", String.class,
				r.order())).doesNotContain("Haemoglobin").doesNotContain("11.2");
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

	private ResultActions critical(String sub) throws Exception {
		return mvc.perform(as(get("/api/v1/professionals/me/critical-lab-results"), sub));
	}

	@Test
	void aCriticalResultIsAnnouncedToTheClinicianAloneAndEscalatedUntilAcknowledged() throws Exception {
		Referral r = referral();
		received(r);
		enter(r.lab().technician(), r, "3.1", null).andExpect(status().isCreated());
		authorise(r.lab().practitioner(), r, 1, true).andExpect(status().isOk());
		deliverAll();
		assertThat(told(r.doctor(), "LAB_RESULT_CRITICAL", r.order())).isEqualTo(1);
		assertThat(told(r.patient(), "LAB_RESULT_READY", r.order())).isZero();
		critical(r.doctor()).andExpect(status().isOk()).andExpect(jsonPath("$.items[0].id").value(r.order()));

		// Nothing before its time; then once per level, and never past the last one.
		service.escalateOverdue(Instant.now().plus(Duration.ofMinutes(29)));
		deliverAll();
		assertThat(told(r.lab().practitioner(), "LAB_CRITICAL_UNACKNOWLEDGED", r.order())).isZero();
		Instant later = Instant.now().plus(Duration.ofMinutes(31));
		service.escalateOverdue(later);
		service.escalateOverdue(later);
		deliverAll();
		assertThat(told(r.lab().practitioner(), "LAB_CRITICAL_UNACKNOWLEDGED", r.order())).isEqualTo(1);
		assertThat(told(r.doctor(), "LAB_RESULT_CRITICAL", r.order())).isEqualTo(2);
		for (int level = 2; level <= 5; level++) {
			service.escalateOverdue(later.plus(Duration.ofHours(level)));
		}
		deliverAll();
		assertThat(told(r.lab().practitioner(), "LAB_CRITICAL_UNACKNOWLEDGED", r.order())).isEqualTo(3);

		String ack = "/api/v1/lab-orders/" + r.order() + "/results/" + r.test() + "/acknowledgement";
		for (int i = 0; i < 2; i++) {
			mvc.perform(json(as(post(ack), r.doctor()), "{\"version\":1}")).andExpect(status().isOk());
		}
		deliverAll();
		assertThat(told(r.patient(), "LAB_RESULT_READY", r.order())).isEqualTo(1);
		critical(r.doctor()).andExpect(status().isOk()).andExpect(jsonPath("$.items.length()").value(0));
	}

	@Test
	void anOrdinaryResultIsAnnouncedToBothAndNeverEscalated() throws Exception {
		Referral r = referral();
		received(r);
		enter(r.lab().technician(), r, "13.0", null).andExpect(status().isCreated());
		deliverAll();
		assertThat(told(r.patient(), "LAB_RESULT_READY", r.order())).isZero();
		authorise(r.lab().practitioner(), r, 1, false).andExpect(status().isOk());
		service.escalateOverdue(Instant.now().plus(Duration.ofDays(2)));
		deliverAll();
		assertThat(told(r.doctor(), "LAB_RESULT_READY", r.order())).isEqualTo(1);
		assertThat(told(r.patient(), "LAB_RESULT_READY", r.order())).isEqualTo(1);
		assertThat(told(r.lab().practitioner(), "LAB_CRITICAL_UNACKNOWLEDGED", r.order())).isZero();
	}

	@Test
	void theCriticalWorkListShowsOnlyTheCallersOwnReferrals() throws Exception {
		Referral r = referral();
		received(r);
		enter(r.lab().technician(), r, "3.1", null).andExpect(status().isCreated());
		authorise(r.lab().practitioner(), r, 1, true).andExpect(status().isOk());
		String other = referral().doctor();

		critical(other).andExpect(status().isOk()).andExpect(jsonPath("$.items.length()").value(0));
		critical(r.lab().practitioner()).andExpect(status().isForbidden());
		critical(r.patient()).andExpect(status().isForbidden());
		mvc.perform(get("/api/v1/professionals/me/critical-lab-results")).andExpect(status().isUnauthorized());
	}

	@Test
	void theCriticalWorkListIsCompleteAndLongestWaitingFirst() throws Exception {
		UUID test = UUID.fromString(approvedTest());
		UUID doctor = UUID.randomUUID();
		Instant base = Instant.now().minus(Duration.ofDays(1));
		// 51 referrals, released in an order unrelated to the order they were asked for in.
		UUID[] byWait = new UUID[51];
		for (int i = 0; i < 51; i++) {
			int wait = (i * 7) % 51;
			byWait[wait] = UUID.randomUUID();
			criticalReferral(byWait[wait], doctor, test, base.plusSeconds(i), base.plusSeconds(3600 + wait));
		}

		assertThat(repository.awaitingAcknowledgement(doctor)).extracting(LabOrder::id).containsExactly(byWait);
	}

	private void criticalReferral(UUID order, UUID doctor, UUID test, Instant asked, Instant released) {
		jdbc.update("""
				insert into laboratory.orders (id, encounter_id, patient_id, subject_id, patient_public_id, facility_id,
				ordered_by, professional_id, clinician_name, created_at) values (?, ?, ?, ?, 'P', ?, ?, ?, 'C', ?)""",
				order, UUID.randomUUID(), UUID.randomUUID(), UUID.randomUUID(), UUID.randomUUID(), doctor,
				UUID.randomUUID(), Timestamp.from(asked));
		jdbc.update("insert into laboratory.order_tests (order_id, test_id) values (?, ?)", order, test);
		jdbc.update("""
				insert into laboratory.results (order_id, test_id, version, values_enc, entered_by, entered_at)
				values (?, ?, 1, 'x', ?, ?)""", order, test, UUID.randomUUID(), Timestamp.from(released));
		jdbc.update("""
				insert into laboratory.authorisations (order_id, test_id, version, critical, authorised_by, authorised_at)
				values (?, ?, 1, true, ?, ?)""", order, test, UUID.randomUUID(), Timestamp.from(released));
	}

	@Test
	void theCriticalWorkListRecordsWhoseResultsItShowed() throws Exception {
		Referral first = referral();
		String again = read(order(first.doctor(), first.encounter(), first.lab(), first.test())
				.andExpect(status().isCreated()), "$.id");
		Referral second = new Referral(first.lab(), first.doctor(), first.patient(), first.encounter(), first.test(), again);
		for (Referral r : new Referral[] { first, second }) {
			received(r);
			enter(r.lab().technician(), r, "3.1", null).andExpect(status().isCreated());
			authorise(r.lab().practitioner(), r, 1, true).andExpect(status().isOk());
		}
		String other = referral().doctor();

		critical(other).andExpect(status().isOk());
		assertThat(shownOnWorkList(other, first.encounter())).isZero();

		critical(first.doctor()).andExpect(status().isOk()).andExpect(jsonPath("$.items.length()").value(2));
		// Two referrals of one consultation: the consultation is recorded once.
		assertThat(shownOnWorkList(first.doctor(), first.encounter())).isEqualTo(1);
	}

	/** Audit entries saying this doctor was shown this consultation's results on the work list. */
	private long shownOnWorkList(String doctor, String encounter) throws Exception {
		Long n = jdbc.queryForObject("""
				select count(*) from audit.audit_events where action = 'LAB_RESULTS_READ' and actor_user_id = ?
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
			received(r);
			enter(r.lab().technician(), r, "3.1", null).andExpect(status().isCreated());
		}
		// Released in another order than they were asked for.
		for (Referral r : new Referral[] { second, third, first }) {
			authorise(r.lab().practitioner(), r, 1, true).andExpect(status().isOk());
		}

		critical(first.doctor()).andExpect(status().isOk())
				.andExpect(jsonPath("$.items[0].id").value(second.order()))
				.andExpect(jsonPath("$.items[1].id").value(third.order()))
				.andExpect(jsonPath("$.items[2].id").value(first.order()));
	}

	@Test
	void finishedReferralsNeverPushWaitingWorkOffTheQueue() throws Exception {
		Referral corrected = referral();
		received(corrected);
		enter(corrected.lab().technician(), corrected, "11.2", null).andExpect(status().isCreated());
		authorise(corrected.lab().practitioner(), corrected, 1, false).andExpect(status().isOk());
		Referral waiting = again(corrected);
		Referral finished = again(corrected);
		received(finished);
		enter(finished.lab().technician(), finished, "11.2", null).andExpect(status().isCreated());
		authorise(finished.lab().practitioner(), finished, 1, false).andExpect(status().isOk());
		Referral urgent = again(corrected);
		received(urgent);
		enter(urgent.lab().technician(), urgent, "3.1", null).andExpect(status().isCreated());
		authorise(urgent.lab().practitioner(), urgent, 1, true).andExpect(status().isOk());
		// A correction waiting to be authorised makes a finished referral work again.
		enter(corrected.lab().technician(), corrected, "11.4", "ENTRY_ERROR").andExpect(status().isCreated());

		// Work still to do first, newest first (an unacknowledged critical result has someone to be telephoned);
		// finished referrals after it.
		queue(corrected.lab().technician(), corrected.lab()).andExpect(status().isOk())
				.andExpect(jsonPath("$.items[0].id").value(urgent.order()))
				.andExpect(jsonPath("$.items[1].id").value(waiting.order()))
				.andExpect(jsonPath("$.items[2].id").value(corrected.order()))
				.andExpect(jsonPath("$.items[3].id").value(finished.order()));
		// Room for work still to do is its own: the finished referral takes none of it.
		assertThat(repository.workQueue(UUID.fromString(corrected.lab().facility()), 3, 0)).extracting(LabOrder::id)
				.containsExactly(UUID.fromString(urgent.order()), UUID.fromString(waiting.order()),
						UUID.fromString(corrected.order()));
	}

	/** Another referral for the same test on the same consultation. */
	private Referral again(Referral r) throws Exception {
		String order = read(order(r.doctor(), r.encounter(), r.lab(), r.test()).andExpect(status().isCreated()), "$.id");
		return new Referral(r.lab(), r.doctor(), r.patient(), r.encounter(), r.test(), order);
	}

	private ResultActions queue(String sub, Lab lab) throws Exception {
		return mvc.perform(as(get("/api/v1/laboratories/" + lab.facility() + "/orders"), sub));
	}

	@Test
	void staffSeeOnlyTheLaboratoriesTheyWorkAt() throws Exception {
		Lab lab = lab();
		lab();

		mvc.perform(as(get("/api/v1/laboratories/mine"), lab.technician())).andExpect(status().isOk())
				.andExpect(jsonPath("$.items.length()").value(1))
				.andExpect(jsonPath("$.items[0].facilityId").value(lab.facility()));
		mvc.perform(as(get("/api/v1/laboratories/mine"), lab.owner())).andExpect(status().isForbidden());
		mvc.perform(as(get("/api/v1/laboratories/mine"), patient())).andExpect(status().isForbidden());
		mvc.perform(get("/api/v1/laboratories/mine")).andExpect(status().isUnauthorized());
	}

	@Test
	void whoeverEnteredAResultCannotAuthoriseIt() throws Exception {
		Referral r = referral();
		received(r);
		enter(r.lab().practitioner(), r, "11.2", null).andExpect(status().isCreated());

		authorise(r.lab().practitioner(), r, 1, false).andExpect(status().isUnprocessableEntity());
	}

	@Test
	void aCriticalResultReachesThePatientOnlyAfterTheClinicianHasSeenIt() throws Exception {
		Referral r = referral();
		received(r);
		enter(r.lab().technician(), r, "4.0", null).andExpect(status().isCreated());
		authorise(r.lab().practitioner(), r, 1, true).andExpect(status().isOk());

		mine(r.patient()).andExpect(jsonPath("$.items[0].status").value("IN_PROGRESS"))
				.andExpect(jsonPath("$.items[0].tests[0].result").doesNotExist());
		String path = "/api/v1/lab-orders/" + r.order() + "/results/" + r.test() + "/acknowledgement";
		mvc.perform(json(as(post(path), r.patient()), "{\"version\":1}")).andExpect(status().isNotFound());
		mvc.perform(json(as(post(path), r.doctor()), "{\"version\":1}")).andExpect(status().isOk())
				.andExpect(jsonPath("$.tests[0].result.acknowledged").value(true));
		mine(r.patient()).andExpect(jsonPath("$.items[0].tests[0].result.values[0].value").value("4.0"));
	}

	@Test
	void aCorrectionIsANewVersion_andTheOldOneStandsUntilItIsAuthorised() throws Exception {
		Referral r = referral();
		received(r);
		enter(r.lab().technician(), r, "11.2", null).andExpect(status().isCreated());
		authorise(r.lab().practitioner(), r, 1, false).andExpect(status().isOk());

		enter(r.lab().technician(), r, "12.1", null).andExpect(status().isUnprocessableEntity());
		enter(r.lab().technician(), r, "12.1", "ENTRY_ERROR").andExpect(status().isCreated());
		mine(r.patient()).andExpect(jsonPath("$.items[0].tests[0].result.version").value(1));
		authorise(r.lab().practitioner(), r, 1, false).andExpect(status().isUnprocessableEntity());
		authorise(r.lab().practitioner(), r, 2, false).andExpect(status().isOk());
		mine(r.patient()).andExpect(jsonPath("$.items[0].tests[0].result.values[0].value").value("12.1"))
				.andExpect(jsonPath("$.items[0].tests[0].result.correctionReason").value("ENTRY_ERROR"));
	}

	@Test
	void nobodyElseSeesOrTouchesTheReferral() throws Exception {
		Referral r = referral();
		Referral other = referral();
		String order = "/api/v1/lab-orders/" + r.order();

		mvc.perform(get("/api/v1/patients/me/lab-orders")).andExpect(status().isUnauthorized());
		mine(other.patient()).andExpect(jsonPath("$.items.length()").value(1))
				.andExpect(jsonPath("$.items[0].id").value(other.order()));
		for (String who : new String[] { other.patient(), other.doctor(), other.lab().technician() }) {
			mvc.perform(as(get("/api/v1/encounters/" + r.encounter() + "/lab-orders"), who)).andExpect(status().isNotFound());
		}
		mvc.perform(as(post(order + "/specimens"), other.lab().technician())).andExpect(status().isNotFound());
		mvc.perform(as(post(order + "/cancellation"), other.doctor())).andExpect(status().isNotFound());
		mvc.perform(as(post(order + "/cancellation"), r.patient())).andExpect(status().isNotFound());
		mvc.perform(as(post("/api/v1/lab-specimens/" + UUID.randomUUID() + "/receipt"), other.patient()))
				.andExpect(status().isForbidden());
		for (String who : new String[] { r.patient(), r.doctor(), r.lab().owner() }) {
			mvc.perform(as(post(order + "/specimens"), who)).andExpect(status().isForbidden());
		}
		mvc.perform(as(get("/api/v1/laboratories/" + r.lab().facility() + "/orders"), other.lab().technician()))
				.andExpect(status().isNotFound());
		order(other.doctor(), r.encounter(), r.lab(), r.test()).andExpect(status().isNotFound());
		offer(other.lab().owner(), r.lab(), r.test()).andExpect(status().isNotFound());
	}

	@Test
	void aRejectedSpecimenIsCollectedAgain_andNoResultComesWithoutOne() throws Exception {
		Referral r = referral();
		enter(r.lab().technician(), r, "11.2", null).andExpect(status().isUnprocessableEntity());
		String first = collected(r);
		mvc.perform(as(post("/api/v1/lab-orders/" + r.order() + "/specimens"), r.lab().technician()))
				.andExpect(status().isUnprocessableEntity());
		mvc.perform(json(as(post("/api/v1/lab-specimens/" + first + "/rejection"), r.lab().technician()),
				"{\"reason\":\"BECAUSE\"}")).andExpect(status().isUnprocessableEntity());
		mvc.perform(json(as(post("/api/v1/lab-specimens/" + first + "/rejection"), r.lab().technician()),
				"{\"reason\":\"HAEMOLYSED\"}")).andExpect(status().isOk())
				.andExpect(jsonPath("$.status").value("RECOLLECTION_NEEDED"));
		mvc.perform(as(post("/api/v1/lab-specimens/" + first + "/receipt"), r.lab().technician()))
				.andExpect(status().isUnprocessableEntity());
		received(r);
		mvc.perform(as(post("/api/v1/lab-orders/" + r.order() + "/cancellation"), r.doctor()))
				.andExpect(status().isUnprocessableEntity());
		enter(r.lab().technician(), r, "<script>", null).andExpect(status().isUnprocessableEntity());
	}

	@Test
	void theTestListNeedsTwoReviewers_andOnlyListedOfferedTestsAreOrdered() throws Exception {
		Referral r = referral();
		String author = reviewerSubject();
		String draft = read(create(author).andExpect(status().isCreated()), "$.id");
		mvc.perform(as(post("/api/v1/admin/lab-tests/" + draft + "/approval"), author)).andExpect(status().isForbidden());
		create(r.lab().owner()).andExpect(status().isForbidden());
		offer(r.lab().owner(), r.lab(), draft).andExpect(status().isUnprocessableEntity());
		order(r.doctor(), r.encounter(), r.lab(), draft).andExpect(status().isUnprocessableEntity());
		order(r.doctor(), r.encounter(), r.lab(), approvedTest()).andExpect(status().isUnprocessableEntity());

		mvc.perform(as(post("/api/v1/lab-orders/" + r.order() + "/cancellation"), r.doctor())).andExpect(status().isOk())
				.andExpect(jsonPath("$.status").value("CANCELLED"));
		mvc.perform(as(post("/api/v1/lab-orders/" + r.order() + "/specimens"), r.lab().technician()))
				.andExpect(status().isUnprocessableEntity());
	}
}
