package tz.healthcare.modules.laboratory.application.service;

import java.time.Duration;
import java.security.SecureRandom;
import java.time.Clock;
import java.time.Instant;
import java.util.ArrayList;
import java.util.Comparator;
import java.util.List;
import java.util.Map;
import java.util.UUID;
import java.util.regex.Pattern;

import org.springframework.stereotype.Service;
import org.springframework.transaction.annotation.Isolation;
import org.springframework.transaction.annotation.Transactional;

import tz.healthcare.modules.laboratory.application.dto.LaboratoryDtos.NewTest;
import tz.healthcare.modules.laboratory.application.dto.LaboratoryDtos.LabWorkplace;
import tz.healthcare.modules.laboratory.application.dto.LaboratoryDtos.LabWorkplaceList;
import tz.healthcare.modules.laboratory.application.dto.LaboratoryDtos.OfferingList;
import tz.healthcare.modules.laboratory.application.dto.LaboratoryDtos.OfferingView;
import tz.healthcare.modules.laboratory.application.dto.LaboratoryDtos.OrderList;
import tz.healthcare.modules.laboratory.application.dto.LaboratoryDtos.OrderTestView;
import tz.healthcare.modules.laboratory.application.dto.LaboratoryDtos.OrderView;
import tz.healthcare.modules.laboratory.application.dto.LaboratoryDtos.ResultView;
import tz.healthcare.modules.laboratory.application.dto.LaboratoryDtos.SpecimenView;
import tz.healthcare.modules.laboratory.application.dto.LaboratoryDtos.TestList;
import tz.healthcare.modules.laboratory.application.dto.LaboratoryDtos.TestView;
import tz.healthcare.modules.laboratory.application.dto.LaboratoryDtos.Value;
import tz.healthcare.modules.laboratory.domain.enums.CorrectionReason;
import tz.healthcare.modules.laboratory.domain.enums.SpecimenRejection;
import tz.healthcare.modules.laboratory.domain.model.LabOrder;
import tz.healthcare.modules.laboratory.domain.model.LabTest;
import tz.healthcare.modules.laboratory.domain.repository.LaboratoryRepository;
import tz.healthcare.shared.audit.AuditEntry;
import tz.healthcare.shared.audit.AuditOutcome;
import tz.healthcare.shared.audit.AuditRecorder;
import tz.healthcare.shared.crypto.FieldCipher;
import tz.healthcare.shared.error.DomainExceptions.Conflict;
import tz.healthcare.shared.error.DomainExceptions.Forbidden;
import tz.healthcare.shared.error.DomainExceptions.NotFound;
import tz.healthcare.shared.error.DomainExceptions.RuleViolation;
import tz.healthcare.shared.model.ServiceFamily;
import tz.healthcare.shared.ports.EncounterDirectory;
import tz.healthcare.shared.ports.EncounterDirectory.EncounterAccess;
import tz.healthcare.shared.ports.FacilityDirectory;
import tz.healthcare.shared.ports.FacilityDirectory.VerifiedFacility;
import tz.healthcare.shared.ports.PatientDirectory;
import tz.healthcare.shared.ports.ProfessionalCatalogue;
import tz.healthcare.shared.ports.ProfessionalDirectory;
import tz.healthcare.shared.security.AccessMatrix;
import tz.healthcare.shared.security.Actor;
import tz.healthcare.shared.security.CurrentActor;
import tz.healthcare.shared.security.Permission;
import tz.healthcare.shared.validation.PlainText;
import tools.jackson.core.type.TypeReference;
import tools.jackson.databind.json.JsonMapper;

/**
 * Laboratory referrals and results. A clinician refers from a consultation, the laboratory's own verified staff work the
 * order, a second person authorises each result, and nothing is ever edited. Threat model:
 * docs/security/PHASE7B_THREAT_MODEL.md.
 */
@Service
public class LaboratoryService {

	private static final JsonMapper JSON = JsonMapper.builder().build();
	private static final Pattern CODE = Pattern.compile("^[A-Z0-9][A-Z0-9_.-]{1,31}$");
	private static final SecureRandom RANDOM = new SecureRandom();
	private static final String ACCESSION_LETTERS = "23456789ABCDEFGHJKLMNPQRSTUVWXYZ";
	private static final int MAX_TESTS = 10;
	private static final int MAX_ORDERS_PER_ENCOUNTER = 5;
	private static final int MAX_VALUES = 40;
	/** The work queue shows this many referrals still to do, then this many finished ones. */
	private static final int QUEUE_OPEN = 200;
	private static final int QUEUE_FINISHED = 50;
	/** Far more unacknowledged critical results than one clinician should ever have. */
	private static final int CRITICAL_LIST_LIMIT = 200;

	/** How long a critical result may wait before it is raised again, and how many times. Clinical decisions. */
	private final int escalationMinutes;
	private final int escalationLevels;

	private final LaboratoryRepository repository;
	private final EncounterDirectory encounters;
	private final ProfessionalDirectory professionals;
	private final ProfessionalCatalogue catalogue;
	private final FacilityDirectory facilities;
	private final PatientDirectory patients;
	private final AuditRecorder audit;
	private final FieldCipher cipher;
	private final Clock clock = Clock.systemUTC();

	LaboratoryService(LaboratoryRepository repository, EncounterDirectory encounters, ProfessionalDirectory professionals,
			ProfessionalCatalogue catalogue, FacilityDirectory facilities, PatientDirectory patients, AuditRecorder audit,
			FieldCipher cipher,
			@org.springframework.beans.factory.annotation.Value("${afya.results.critical-escalation-minutes:30}") int escalationMinutes,
			@org.springframework.beans.factory.annotation.Value("${afya.results.critical-escalation-levels:3}") int escalationLevels) {
		this.escalationMinutes = escalationMinutes;
		this.escalationLevels = escalationLevels;
		this.repository = repository;
		this.encounters = encounters;
		this.professionals = professionals;
		this.catalogue = catalogue;
		this.facilities = facilities;
		this.patients = patients;
		this.audit = audit;
		this.cipher = cipher;
	}

	// ---- the test list ----

	@Transactional("laboratoryTx")
	public TestView createTest(NewTest c) {
		Actor actor = require(Permission.SERVICE_CATALOGUE_AUTHOR);
		String code = c.code() == null ? "" : c.code().strip();
		if (!CODE.matcher(code).matches()) {
			throw new RuleViolation("A test code has capital letters, digits, '_', '.' or '-' only.");
		}
		String preparation = c.preparation() == null || c.preparation().isBlank() ? null
				: text(c.preparation(), 1, 500, "preparation");
		LabTest test = new LabTest(UUID.randomUUID(), code, text(c.name(), 2, 120, "name"),
				text(c.specimenType(), 2, 60, "specimen type"), preparation, actor.userId(), clock.instant(), "DRAFT");
		if (!repository.insertTest(test)) {
			throw new Conflict("This test code is already used.");
		}
		record("LAB_TEST_DRAFT_CREATED", actor, "labTest", test.id(), Map.of());
		return view(test);
	}

	@Transactional("laboratoryTx")
	public TestView approveTest(UUID id) {
		Actor actor = require(Permission.SERVICE_CATALOGUE_APPROVE);
		LabTest test = test(id);
		if (!"DRAFT".equals(test.status())) {
			throw new RuleViolation("Only a draft can be approved.");
		}
		if (test.createdBy().equals(actor.userId())) {
			throw new Forbidden("A reviewer cannot approve their own entry.");
		}
		if (!repository.recordTestEvent(id, "APPROVED", actor.userId(), clock.instant())) {
			throw new Conflict("The entry changed. Reload and try again.");
		}
		record("LAB_TEST_APPROVED", actor, "labTest", id, Map.of());
		return view(test(id));
	}

	@Transactional("laboratoryTx")
	public TestView withdrawTest(UUID id) {
		Actor actor = require(Permission.SERVICE_CATALOGUE_APPROVE);
		test(id);
		if (!repository.recordTestEvent(id, "WITHDRAWN", actor.userId(), clock.instant())) {
			throw new RuleViolation("This entry is already withdrawn.");
		}
		record("LAB_TEST_WITHDRAWN", actor, "labTest", id, Map.of());
		return view(test(id));
	}

	@Transactional(value = "laboratoryTx", readOnly = true)
	public TestList testsForReview() {
		Actor actor = CurrentActor.require();
		if (!actor.can(Permission.SERVICE_CATALOGUE_AUTHOR) && !actor.can(Permission.SERVICE_CATALOGUE_APPROVE)) {
			throw denied();
		}
		return new TestList(repository.tests(null, 500).stream().map(LaboratoryService::view).toList());
	}

	@Transactional(value = "laboratoryTx", readOnly = true)
	public TestList activeTests() {
		CurrentActor.require();
		return new TestList(repository.tests("ACTIVE", 500).stream().map(LaboratoryService::view).toList());
	}

	// ---- what a laboratory offers ----

	@Transactional("laboratoryTx")
	public OfferingView offer(UUID facilityId, UUID testId, int priceTzs, boolean offered) {
		Actor actor = CurrentActor.require();
		boolean manager = facilities.activeMemberRole(facilityId, actor.userId())
				.map(role -> AccessMatrix.of("FACILITY:" + role).contains(Permission.FACILITY_PROFILE_UPDATE)).orElse(false);
		if (!manager || laboratory(facilityId).isEmpty()) {
			throw new NotFound("Laboratory not found.");
		}
		LabTest test = repository.findTest(testId).filter(LabTest::active)
				.orElseThrow(() -> new RuleViolation("This test cannot be offered."));
		if (priceTzs < 0 || priceTzs > 100_000_000) {
			throw new RuleViolation("The price is out of range.");
		}
		repository.saveOffering(facilityId, testId, priceTzs, offered, actor.userId(), clock.instant());
		record("LAB_OFFERING_SET", actor, "facility", facilityId,
				Map.of("testId", testId.toString(), "offered", String.valueOf(offered)));
		return new OfferingView(view(test), priceTzs, offered);
	}

	@Transactional(value = "laboratoryTx", readOnly = true)
	public OfferingList offerings(UUID facilityId) {
		CurrentActor.require();
		if (laboratory(facilityId).isEmpty()) {
			throw new NotFound("Laboratory not found.");
		}
		return new OfferingList(repository.offerings(facilityId).stream().filter(o -> o.offered() && o.test().active())
				.map(o -> new OfferingView(view(o.test()), o.priceTzs(), true)).toList());
	}

	// ---- the referring clinician ----

	@Transactional("laboratoryTx")
	public OrderView order(UUID encounterId, UUID facilityId, List<UUID> testIds) {
		Actor actor = CurrentActor.require();
		var staff = staff(actor, Permission.LAB_ORDER_PLACE);
		var encounter = encounters.find(actor, encounterId).filter(EncounterAccess::responsibleProfessional)
				.map(EncounterAccess::encounter).filter(e -> e.professionalId().equals(staff.professionalId()))
				.orElseThrow(() -> new NotFound("Consultation not found."));
		if (!"IN_PROGRESS".equals(encounter.status()) || !"CONSULTATION".equals(encounter.family())) {
			throw new RuleViolation("A test can only be requested in a consultation that is in progress.");
		}
		if (testIds == null || testIds.isEmpty() || testIds.size() > MAX_TESTS
				|| testIds.stream().distinct().count() != testIds.size()) {
			throw new RuleViolation("A referral has 1 to " + MAX_TESTS + " different tests.");
		}
		if (laboratory(facilityId).isEmpty()) {
			throw new RuleViolation("That laboratory is not available.");
		}
		var offered = repository.offerings(facilityId).stream().filter(o -> o.offered() && o.test().active())
				.map(o -> o.test().id()).toList();
		if (!offered.containsAll(testIds)) {
			throw new RuleViolation("The laboratory does not offer one of these tests.");
		}
		repository.lock(encounterId);
		if (repository.ofEncounter(encounterId).size() >= MAX_ORDERS_PER_ENCOUNTER) {
			throw new RuleViolation("This consultation already has the most referrals allowed.");
		}
		LabOrder order = new LabOrder(UUID.randomUUID(), encounterId, encounter.patientId(), encounter.subjectId(),
				encounter.subjectPublicId(), facilityId, actor.userId(), staff.professionalId(), staff.displayName(),
				clock.instant(), false, testIds, List.of(), List.of());
		repository.insertOrder(order);
		record("LAB_ORDER_PLACED", actor, "labOrder", order.id(), Map.of("facility", facilityId.toString()));
		return view(order, Reader.CLINICIAN);
	}

	@Transactional(value = "laboratoryTx", readOnly = true)
	public OrderList forEncounter(UUID encounterId) {
		Actor actor = CurrentActor.require();
		var access = encounters.find(actor, encounterId)
				.orElseThrow(() -> new NotFound("Consultation not found."));
		Reader reader = access.responsibleProfessional() ? Reader.CLINICIAN : Reader.PATIENT;
		List<OrderView> items = repository.ofEncounter(encounterId).stream().map(o -> view(o, reader)).toList();
		record("LAB_RESULTS_READ", actor, "encounter", encounterId, Map.of("reader", reader.name()));
		return new OrderList(items);
	}

	@Transactional("laboratoryTx")
	public OrderView cancel(UUID orderId) {
		Actor actor = CurrentActor.require();
		referrer(actor, orderId);
		repository.lock(orderId);
		LabOrder order = referrer(actor, orderId);
		if (order.cancelled() || order.specimenReceived()) {
			throw new RuleViolation("This referral can no longer be cancelled.");
		}
		repository.cancel(orderId, actor.userId(), clock.instant());
		record("LAB_ORDER_CANCELLED", actor, "labOrder", orderId, Map.of());
		return view(found(orderId), Reader.CLINICIAN);
	}

	/** The referring clinician says they have seen a critical result; only then does the patient see it. */
	@Transactional("laboratoryTx")
	public OrderView acknowledge(UUID orderId, UUID testId, int version) {
		Actor actor = CurrentActor.require();
		referrer(actor, orderId);
		repository.lock(orderId);
		LabOrder order = referrer(actor, orderId);
		var result = order.results().stream()
				.filter(r -> r.testId().equals(testId) && r.version() == version && r.authorised() && r.critical()).findFirst()
				.orElseThrow(() -> new RuleViolation("There is no critical result of that version to acknowledge."));
		if (result.acknowledgedAt() == null) {
			repository.acknowledge(orderId, testId, version, actor.userId(), clock.instant());
			record("LAB_CRITICAL_ACKNOWLEDGED", actor, "labOrder", orderId, Map.of("testId", testId.toString()));
			tellPatientIfReady(found(orderId));
		}
		return view(found(orderId), Reader.CLINICIAN);
	}

	// ---- the patient ----

	@Transactional(value = "laboratoryTx", readOnly = true)
	public OrderList mine() {
		Actor actor = CurrentActor.require();
		var patient = patients.findByUser(actor.userId()).orElseThrow(LaboratoryService::denied);
		List<OrderView> items = repository.ofPatient(patient.patientId(), 50).stream()
				.filter(o -> o.subjectId().equals(patient.patientId())
						|| patients.findDependant(patient.patientId(), o.subjectId()).isPresent())
				.map(o -> view(o, Reader.PATIENT)).toList();
		record("LAB_RESULTS_READ", actor, "patient", patient.patientId(), Map.of("reader", "PATIENT"));
		return new OrderList(items);
	}

	// ---- the laboratory ----

	/** Where this person is approved to do laboratory work; empty when nowhere. */
	@Transactional(value = "laboratoryTx", readOnly = true)
	public LabWorkplaceList workplaces() {
		Actor actor = CurrentActor.require();
		var staff = staff(actor, Permission.LAB_ORDER_READ);
		return new LabWorkplaceList(facilities.approvedFacilitiesOf(staff.professionalId()).stream()
				.filter(f -> f.services().containsKey(ServiceFamily.LABORATORY))
				.map(f -> new LabWorkplace(f.id(), f.name(), f.addressText())).toList());
	}

	@Transactional(value = "laboratoryTx", readOnly = true, isolation = Isolation.REPEATABLE_READ)
	public OrderList queue(UUID facilityId) {
		Actor actor = CurrentActor.require();
		var staff = staff(actor, Permission.LAB_ORDER_READ);
		if (!worksAt(staff, facilityId)) {
			throw new NotFound("Laboratory not found.");
		}
		List<OrderView> items = repository.workQueue(facilityId, QUEUE_OPEN, QUEUE_FINISHED).stream()
				.map(o -> view(o, Reader.LABORATORY)).toList();
		record("LAB_QUEUE_READ", actor, "facility", facilityId, Map.of("count", String.valueOf(items.size())));
		return new OrderList(items);
	}

	@Transactional("laboratoryTx")
	public OrderView collect(UUID orderId) {
		Actor actor = CurrentActor.require();
		LabOrder order = atMyLaboratory(actor, orderId, Permission.LAB_SPECIMEN_HANDLE);
		if (order.specimenReceived() || order.specimens().stream().anyMatch(s -> s.received() == null)) {
			throw new RuleViolation("A specimen is already waiting or received.");
		}
		StringBuilder accession = new StringBuilder("LB-");
		for (int i = 0; i < 10; i++) {
			accession.append(ACCESSION_LETTERS.charAt(RANDOM.nextInt(ACCESSION_LETTERS.length())));
		}
		if (!repository.insertSpecimen(UUID.randomUUID(), orderId, accession.toString(), actor.userId(), clock.instant())) {
			throw new Conflict("Try again.");
		}
		record("LAB_SPECIMEN_COLLECTED", actor, "labOrder", orderId, Map.of());
		return view(found(orderId), Reader.LABORATORY);
	}

	/** {@code rejection} null means the specimen is received. */
	@Transactional("laboratoryTx")
	public OrderView decideSpecimen(UUID specimenId, String rejection) {
		Actor actor = CurrentActor.require();
		staff(actor, Permission.LAB_SPECIMEN_HANDLE);
		UUID orderId = repository.orderOfSpecimen(specimenId)
				.orElseThrow(() -> new NotFound("Referral not found."));
		atMyLaboratory(actor, orderId, Permission.LAB_SPECIMEN_HANDLE);
		String reason = rejection == null ? null : choice(SpecimenRejection.class, rejection).name();
		if (!repository.decideSpecimen(specimenId, rejection == null, reason, actor.userId(), clock.instant())) {
			throw new RuleViolation("This specimen has already been decided.");
		}
		record(rejection == null ? "LAB_SPECIMEN_RECEIVED" : "LAB_SPECIMEN_REJECTED", actor, "labOrder", orderId, Map.of());
		return view(found(orderId), Reader.LABORATORY);
	}

	/** Enters a result, or a corrected one. It is shown to nobody outside the laboratory until authorised. */
	@Transactional("laboratoryTx")
	public OrderView enter(UUID orderId, UUID testId, List<Value> values, String correctionReason) {
		Actor actor = CurrentActor.require();
		LabOrder order = atMyLaboratory(actor, orderId, Permission.LAB_TEST_PERFORM);
		if (!order.testIds().contains(testId)) {
			throw new RuleViolation("That test is not on this referral.");
		}
		if (!order.specimenReceived()) {
			throw new RuleViolation("No specimen has been received.");
		}
		var versions = order.results().stream().filter(r -> r.testId().equals(testId)).toList();
		int version = versions.size() + 1;
		if (version > 20) {
			throw new RuleViolation("This result has been corrected too many times.");
		}
		boolean correcting = versions.stream().anyMatch(LabOrder.Result::authorised);
		if (correcting != (correctionReason != null)) {
			throw new RuleViolation("Give a correction reason when, and only when, replacing an authorised result.");
		}
		String reason = correctionReason == null ? null : choice(CorrectionReason.class, correctionReason).name();
		String json = JSON.writeValueAsString(checked(values));
		repository.insertResult(orderId, testId, version, cipher.encrypt(json, context(orderId, testId, version)), reason,
				actor.userId(), clock.instant());
		record("LAB_RESULT_ENTERED", actor, "labOrder", orderId,
				Map.of("testId", testId.toString(), "version", String.valueOf(version)));
		return view(found(orderId), Reader.LABORATORY);
	}

	/** A second person releases the latest version and says whether it is critical. */
	@Transactional("laboratoryTx")
	public OrderView authorise(UUID orderId, UUID testId, int version, boolean critical) {
		Actor actor = CurrentActor.require();
		LabOrder order = atMyLaboratory(actor, orderId, Permission.LAB_RESULT_AUTHORISE);
		var latest = order.results().stream().filter(r -> r.testId().equals(testId))
				.max(Comparator.comparingInt(LabOrder.Result::version))
				.orElseThrow(() -> new RuleViolation("There is no result to authorise."));
		if (latest.version() != version || latest.authorised()) {
			throw new RuleViolation("That is not the version waiting to be authorised. Reload.");
		}
		if (latest.enteredBy().equals(actor.userId())) {
			throw new RuleViolation("Someone else must authorise a result you entered.");
		}
		if (!repository.authorise(orderId, testId, version, critical, actor.userId(), clock.instant())) {
			throw new Conflict("The result changed. Reload and try again.");
		}
		record("LAB_RESULT_AUTHORISED", actor, "labOrder", orderId,
				Map.of("testId", testId.toString(), "critical", String.valueOf(critical)));
		announceRelease(found(orderId), critical);
		return view(found(orderId), Reader.LABORATORY);
	}

	// ---- notifications and escalation (docs/security/PHASE7D_THREAT_MODEL.md) ----

	/** The clinician is told of a critical result at once, and otherwise when the whole referral is ready. */
	private void announceRelease(LabOrder order, boolean critical) {
		if (critical) {
			notify("LAB_RESULT_CRITICAL", order.orderedBy(), order.id());
		}
		else if ("COMPLETED".equals(order.status()) && !held(order)) {
			notify("LAB_RESULT_READY", order.orderedBy(), order.id());
		}
		tellPatientIfReady(order);
	}

	/** True while any test's latest released result is critical and nobody has acknowledged it. */
	private static boolean held(LabOrder order) {
		return order.testIds().stream().anyMatch(testId -> order.results().stream()
				.filter(r -> r.testId().equals(testId) && r.authorised())
				.max(Comparator.comparingInt(LabOrder.Result::version))
				.filter(r -> r.critical() && r.acknowledgedAt() == null).isPresent());
	}

	/** Only when everything may be read, so the notification itself says nothing about a result that is held. */
	private void tellPatientIfReady(LabOrder order) {
		if ("COMPLETED".equals(order.status()) && !held(order)) {
			account(order.patientId(), order.subjectId()).ifPresent(user -> notify("LAB_RESULT_READY", user, order.id()));
		}
	}

	/**
	 * Raises each overdue critical result once per level: to the clinician who asked for it, and to whoever released it so
	 * that they can telephone. Returns how many were raised.
	 */
	@Transactional("laboratoryTx")
	public int escalateOverdue(Instant now) {
		int raised = 0;
		Instant before = now.minus(Duration.ofMinutes(escalationMinutes));
		for (var due : repository.overdueCriticals(before, escalationLevels, 100)) {
			repository.lock(due.orderId());
			boolean stillOpen = found(due.orderId()).results().stream().anyMatch(r -> r.testId().equals(due.testId())
					&& r.version() == due.version() && r.acknowledgedAt() == null);
			if (stillOpen && repository.recordEscalation(due.orderId(), due.testId(), due.version(), due.level() + 1, now)) {
				notify("LAB_RESULT_CRITICAL", due.orderedBy(), due.orderId());
				notify("LAB_CRITICAL_UNACKNOWLEDGED", due.releasedBy(), due.orderId());
				audit.record(AuditEntry.of("LAB_CRITICAL_ESCALATED", AuditOutcome.SUCCESS, null, "labOrder",
						due.orderId().toString(), Map.of("level", String.valueOf(due.level() + 1))));
				raised++;
			}
		}
		return raised;
	}

	/** The clinician's own unacknowledged critical results. */
	@Transactional(value = "laboratoryTx", readOnly = true)
	public OrderList awaitingAcknowledgement() {
		Actor actor = CurrentActor.require();
		staff(actor, Permission.LAB_ORDER_PLACE);
		List<LabOrder> orders = repository.awaitingAcknowledgement(actor.userId(), CRITICAL_LIST_LIMIT).stream()
				.filter(o -> encounters.find(actor, o.encounterId()).filter(EncounterAccess::responsibleProfessional)
						.isPresent())
				.toList();
		record("LAB_RESULTS_READ", actor, "professional", actor.userId(), Map.of("reader", "CLINICIAN"));
		// The list shows results of several patients: each consultation shown is recorded, as when opened on its own.
		orders.stream().map(LabOrder::encounterId).distinct().forEach(encounterId -> record("LAB_RESULTS_READ", actor,
				"encounter", encounterId, Map.of("reader", "CLINICIAN", "via", "CRITICAL_LIST")));
		return new OrderList(orders.stream().map(o -> view(o, Reader.CLINICIAN)).toList());
	}

	private void notify(String kind, UUID recipientUserId, UUID orderId) {
		repository.enqueueNotification(kind, recipientUserId, orderId, clock.instant());
	}

	/** The account to tell about this subject: none once a guardianship has ended. */
	private java.util.Optional<UUID> account(UUID patientId, UUID subjectId) {
		if (!subjectId.equals(patientId) && patients.findDependant(patientId, subjectId).isEmpty()) {
			return java.util.Optional.empty();
		}
		return patients.accountOf(patientId);
	}

	// ---- rules ----

	private enum Reader {
		CLINICIAN, PATIENT, LABORATORY
	}

	private record Staff(UUID professionalId, String displayName) {
	}

	/** A verified professional whose profession holds the right. */
	private Staff staff(Actor actor, Permission permission) {
		var ref = professionals.findByUser(actor.userId()).orElseThrow(LaboratoryService::denied);
		var current = catalogue.findDiscoverable(List.of(ref.professionalId()), null).stream().findFirst()
				.orElseThrow(LaboratoryService::denied);
		if (!AccessMatrix.of("PROFESSION:" + current.professionCode()).contains(permission)) {
			throw denied();
		}
		return new Staff(current.professionalId(), current.displayName());
	}

	private boolean worksAt(Staff staff, UUID facilityId) {
		return laboratory(facilityId).isPresent() && facilities.isApprovedAffiliate(facilityId, staff.professionalId());
	}

	/** Locks the order, then checks: staff of another laboratory are told there is no such order. */
	private LabOrder atMyLaboratory(Actor actor, UUID orderId, Permission permission) {
		var staff = staff(actor, permission);
		repository.findOrder(orderId).filter(o -> worksAt(staff, o.facilityId()))
				.orElseThrow(() -> new NotFound("Referral not found."));
		repository.lock(orderId);
		LabOrder order = found(orderId);
		if (order.cancelled()) {
			throw new RuleViolation("This referral was cancelled.");
		}
		return order;
	}

	private LabOrder referrer(Actor actor, UUID orderId) {
		return repository.findOrder(orderId)
				.filter(o -> encounters.find(actor, o.encounterId()).filter(EncounterAccess::responsibleProfessional)
						.isPresent())
				.orElseThrow(() -> new NotFound("Referral not found."));
	}

	private LabOrder found(UUID id) {
		return repository.findOrder(id).orElseThrow(() -> new NotFound("Referral not found."));
	}

	private java.util.Optional<VerifiedFacility> laboratory(UUID facilityId) {
		return facilities.verifiedFacility(facilityId).filter(f -> f.services().containsKey(ServiceFamily.LABORATORY));
	}

	private LabTest test(UUID id) {
		return repository.findTest(id).orElseThrow(() -> new NotFound("Test not found."));
	}

	private static List<Value> checked(List<Value> values) {
		if (values == null || values.isEmpty() || values.size() > MAX_VALUES) {
			throw new RuleViolation("A result has 1 to " + MAX_VALUES + " values.");
		}
		List<Value> out = new ArrayList<>();
		for (Value v : values) {
			out.add(new Value(text(v.analyte(), 1, 80, "analyte"), clinical(v.value(), 1, 200, "value"),
					v.unit() == null || v.unit().isBlank() ? null : clinical(v.unit(), 1, 30, "unit"),
					v.referenceRange() == null || v.referenceRange().isBlank() ? null
							: clinical(v.referenceRange(), 1, 60, "reference range")));
		}
		return out;
	}

	private static String text(String value, int min, int max, String what) {
		return sized(PlainText.check(required(value, what)), min, max, what);
	}

	/** Allows signs such as "&lt;5" that results need. */
	private static String clinical(String value, int min, int max, String what) {
		return sized(PlainText.checkClinical(required(value, what)), min, max, what);
	}

	private static String required(String value, String what) {
		if (value == null || value.isBlank()) {
			throw new RuleViolation("The " + what + " is required.");
		}
		return value.strip();
	}

	private static String sized(String value, int min, int max, String what) {
		if (value.length() < min || value.length() > max) {
			throw new RuleViolation("The " + what + " has the wrong length.");
		}
		return value;
	}

	private static <E extends Enum<E>> E choice(Class<E> type, String value) {
		try {
			return Enum.valueOf(type, value);
		}
		catch (IllegalArgumentException e) {
			throw new RuleViolation("That is not one of the known values.");
		}
	}

	private static Actor require(Permission permission) {
		Actor actor = CurrentActor.require();
		if (!actor.can(permission)) {
			throw denied();
		}
		return actor;
	}

	private static Forbidden denied() {
		return new Forbidden("Access is denied.");
	}

	private static String context(UUID orderId, UUID testId, int version) {
		return "laboratory.result|" + orderId + "|" + testId + "|" + version;
	}

	private void record(String action, Actor actor, String targetType, UUID target, Map<String, String> detail) {
		audit.record(AuditEntry.of(action, AuditOutcome.SUCCESS, actor.userId(), targetType, target.toString(), detail));
	}

	private static TestView view(LabTest t) {
		return new TestView(t.id(), t.code(), t.name(), t.specimenType(), t.preparation(), t.status());
	}

	/**
	 * The laboratory sees the latest version, entered or authorised. Everyone else sees the latest authorised one, and the
	 * patient does not see a critical one until the clinician has acknowledged it.
	 */
	private OrderView view(LabOrder o, Reader reader) {
		List<OrderTestView> tests = o.testIds().stream().map(testId -> {
			LabTest test = test(testId);
			var shown = o.results().stream().filter(r -> r.testId().equals(testId))
					.filter(r -> reader == Reader.LABORATORY || r.authorised())
					.max(Comparator.comparingInt(LabOrder.Result::version)).orElse(null);
			// To the patient a held critical result looks exactly like one that is not ready.
			boolean held = reader == Reader.PATIENT && shown != null && shown.critical() && shown.acknowledgedAt() == null;
			return new OrderTestView(testId, test.code(), test.name(), shown == null || held ? null : result(o.id(), shown));
		}).toList();
		String status = o.status();
		if (reader == Reader.PATIENT && "COMPLETED".equals(status) && tests.stream().anyMatch(t -> t.result() == null)) {
			status = "IN_PROGRESS";
		}
		List<SpecimenView> specimens = o.specimens().stream()
				.map(s -> new SpecimenView(s.id(), s.accession(), s.collectedAt(),
						s.received() == null ? "COLLECTED" : s.received() ? "RECEIVED" : "REJECTED", s.reason()))
				.toList();
		return new OrderView(o.id(), o.encounterId(), o.facilityId(),
				facilities.verifiedFacility(o.facilityId()).map(VerifiedFacility::name).orElse(null), o.patientPublicId(),
				o.clinicianName(), status, o.createdAt(), specimens, tests);
	}

	private ResultView result(UUID orderId, LabOrder.Result r) {
		List<Value> values = JSON.readValue(cipher.decrypt(r.valuesEnc(), context(orderId, r.testId(), r.version())),
				new TypeReference<List<Value>>() {
				});
		return new ResultView(r.version(), values, r.critical(), r.authorised(), r.acknowledgedAt() != null,
				r.correctionReason(), r.enteredAt(), r.authorisedAt());
	}
}
