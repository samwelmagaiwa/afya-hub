package tz.healthcare.modules.radiology.application.service;

import java.time.Clock;
import java.time.Duration;
import java.time.Instant;
import java.util.List;
import java.util.Map;
import java.util.Optional;
import java.util.UUID;
import java.util.regex.Pattern;

import org.springframework.stereotype.Service;
import org.springframework.transaction.annotation.Isolation;
import org.springframework.transaction.annotation.Transactional;

import tz.healthcare.modules.radiology.application.dto.RadiologyDtos.ExaminationList;
import tz.healthcare.modules.radiology.application.dto.RadiologyDtos.ExaminationView;
import tz.healthcare.modules.radiology.application.dto.RadiologyDtos.ImagingOfferingList;
import tz.healthcare.modules.radiology.application.dto.RadiologyDtos.ImagingOfferingView;
import tz.healthcare.modules.radiology.application.dto.RadiologyDtos.ImagingOrderList;
import tz.healthcare.modules.radiology.application.dto.RadiologyDtos.ImagingOrderView;
import tz.healthcare.modules.radiology.application.dto.RadiologyDtos.ImagingReportView;
import tz.healthcare.modules.radiology.application.dto.RadiologyDtos.NewExamination;
import tz.healthcare.modules.radiology.application.dto.RadiologyDtos.ImagingWorkplace;
import tz.healthcare.modules.radiology.application.dto.RadiologyDtos.ImagingWorkplaceList;
import tz.healthcare.modules.radiology.application.dto.RadiologyDtos.ReportContent;
import tz.healthcare.modules.radiology.domain.model.Examination;
import tz.healthcare.modules.radiology.domain.model.ImagingOrder;
import tz.healthcare.modules.radiology.domain.repository.RadiologyRepository;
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
import tools.jackson.databind.json.JsonMapper;

/**
 * Radiology referrals and reports. A clinician refers from a consultation, the centre's radiographer performs, a doctor of
 * the centre writes the report, and nothing is ever edited. Threat model: docs/security/PHASE7C_THREAT_MODEL.md.
 */
@Service
public class RadiologyService {

	private static final JsonMapper JSON = JsonMapper.builder().build();
	private static final Pattern CODE = Pattern.compile("^[A-Z0-9][A-Z0-9_.-]{1,31}$");
	/** A plain identifier: no slash or colon, so a web address cannot be stored as one. */
	private static final Pattern STUDY_ID = Pattern.compile("^[A-Za-z0-9._-]{1,64}$");
	private static final List<String> MODALITIES = List.of("XRAY", "ULTRASOUND", "CT", "MRI", "MAMMOGRAPHY",
			"FLUOROSCOPY");
	private static final List<String> CORRECTIONS = List.of("ENTRY_ERROR", "FURTHER_REVIEW", "WRONG_IMAGES",
			"NEW_INFORMATION", "OTHER");
	private static final int MAX_ORDERS_PER_ENCOUNTER = 5;
	/** The work queue shows this many referrals still to do, then this many finished ones. */
	private static final int QUEUE_OPEN = 200;
	private static final int QUEUE_FINISHED = 50;
	/** Far more unacknowledged critical reports than one clinician should ever have. */
	private static final int CRITICAL_LIST_LIMIT = 200;

	/** How long a critical result may wait before it is raised again, and how many times. Clinical decisions. */
	private final int escalationMinutes;
	private final int escalationLevels;

	private final RadiologyRepository repository;
	private final EncounterDirectory encounters;
	private final ProfessionalDirectory professionals;
	private final ProfessionalCatalogue catalogue;
	private final FacilityDirectory facilities;
	private final PatientDirectory patients;
	private final AuditRecorder audit;
	private final FieldCipher cipher;
	private final Clock clock = Clock.systemUTC();

	RadiologyService(RadiologyRepository repository, EncounterDirectory encounters, ProfessionalDirectory professionals,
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

	// ---- the examination list ----

	@Transactional("radiologyTx")
	public ExaminationView createExamination(NewExamination c) {
		Actor actor = require(Permission.SERVICE_CATALOGUE_AUTHOR);
		String code = c.code() == null ? "" : c.code().strip();
		if (!CODE.matcher(code).matches()) {
			throw new RuleViolation("An examination code has capital letters, digits, '_', '.' or '-' only.");
		}
		String preparation = c.preparation() == null || c.preparation().isBlank() ? null
				: text(c.preparation(), 1, 500, "preparation");
		Examination examination = new Examination(UUID.randomUUID(), code, text(c.name(), 2, 120, "name"),
				known(MODALITIES, c.modality()), preparation, actor.userId(), clock.instant(), "DRAFT");
		if (!repository.insertExamination(examination)) {
			throw new Conflict("This examination code is already used.");
		}
		record("IMAGING_EXAMINATION_DRAFT_CREATED", actor, "imagingExamination", examination.id(), Map.of());
		return view(examination);
	}

	@Transactional("radiologyTx")
	public ExaminationView approveExamination(UUID id) {
		Actor actor = require(Permission.SERVICE_CATALOGUE_APPROVE);
		Examination examination = examination(id);
		if (!"DRAFT".equals(examination.status())) {
			throw new RuleViolation("Only a draft can be approved.");
		}
		if (examination.createdBy().equals(actor.userId())) {
			throw new Forbidden("A reviewer cannot approve their own entry.");
		}
		if (!repository.recordExaminationEvent(id, "APPROVED", actor.userId(), clock.instant())) {
			throw new Conflict("The entry changed. Reload and try again.");
		}
		record("IMAGING_EXAMINATION_APPROVED", actor, "imagingExamination", id, Map.of());
		return view(examination(id));
	}

	@Transactional("radiologyTx")
	public ExaminationView withdrawExamination(UUID id) {
		Actor actor = require(Permission.SERVICE_CATALOGUE_APPROVE);
		examination(id);
		if (!repository.recordExaminationEvent(id, "WITHDRAWN", actor.userId(), clock.instant())) {
			throw new RuleViolation("This entry is already withdrawn.");
		}
		record("IMAGING_EXAMINATION_WITHDRAWN", actor, "imagingExamination", id, Map.of());
		return view(examination(id));
	}

	@Transactional(value = "radiologyTx", readOnly = true)
	public ExaminationList examinationsForReview() {
		Actor actor = CurrentActor.require();
		if (!actor.can(Permission.SERVICE_CATALOGUE_AUTHOR) && !actor.can(Permission.SERVICE_CATALOGUE_APPROVE)) {
			throw denied();
		}
		return new ExaminationList(repository.examinations(null, 500).stream().map(RadiologyService::view).toList());
	}

	@Transactional(value = "radiologyTx", readOnly = true)
	public ExaminationList activeExaminations() {
		CurrentActor.require();
		return new ExaminationList(repository.examinations("ACTIVE", 500).stream().map(RadiologyService::view).toList());
	}

	// ---- what a centre offers ----

	@Transactional("radiologyTx")
	public ImagingOfferingView offer(UUID facilityId, UUID examinationId, int priceTzs, boolean offered) {
		Actor actor = CurrentActor.require();
		boolean manager = facilities.activeMemberRole(facilityId, actor.userId())
				.map(role -> AccessMatrix.of("FACILITY:" + role).contains(Permission.FACILITY_PROFILE_UPDATE)).orElse(false);
		if (!manager || centre(facilityId).isEmpty()) {
			throw new NotFound("Radiology centre not found.");
		}
		Examination examination = repository.findExamination(examinationId).filter(Examination::active)
				.orElseThrow(() -> new RuleViolation("This examination cannot be offered."));
		if (priceTzs < 0 || priceTzs > 100_000_000) {
			throw new RuleViolation("The price is out of range.");
		}
		repository.saveOffering(facilityId, examinationId, priceTzs, offered, actor.userId(), clock.instant());
		record("IMAGING_OFFERING_SET", actor, "facility", facilityId,
				Map.of("examinationId", examinationId.toString(), "offered", String.valueOf(offered)));
		return new ImagingOfferingView(view(examination), priceTzs, offered);
	}

	@Transactional(value = "radiologyTx", readOnly = true)
	public ImagingOfferingList offerings(UUID facilityId) {
		CurrentActor.require();
		if (centre(facilityId).isEmpty()) {
			throw new NotFound("Radiology centre not found.");
		}
		return new ImagingOfferingList(repository.offerings(facilityId).stream()
				.filter(o -> o.offered() && o.examination().active())
				.map(o -> new ImagingOfferingView(view(o.examination()), o.priceTzs(), true)).toList());
	}

	// ---- the referring clinician ----

	@Transactional("radiologyTx")
	public ImagingOrderView order(UUID encounterId, UUID facilityId, UUID examinationId) {
		Actor actor = CurrentActor.require();
		var staff = staff(actor, Permission.IMAGING_ORDER_PLACE);
		var encounter = encounters.find(actor, encounterId).filter(EncounterAccess::responsibleProfessional)
				.map(EncounterAccess::encounter).filter(e -> e.professionalId().equals(staff.professionalId()))
				.orElseThrow(() -> new NotFound("Consultation not found."));
		if (!"IN_PROGRESS".equals(encounter.status()) || !"CONSULTATION".equals(encounter.family())) {
			throw new RuleViolation("An examination can only be requested in a consultation that is in progress.");
		}
		if (centre(facilityId).isEmpty()) {
			throw new RuleViolation("That radiology centre is not available.");
		}
		if (repository.offerings(facilityId).stream()
				.noneMatch(o -> o.offered() && o.examination().active() && o.examination().id().equals(examinationId))) {
			throw new RuleViolation("The centre does not offer this examination.");
		}
		repository.lock(encounterId);
		if (repository.ofEncounter(encounterId).size() >= MAX_ORDERS_PER_ENCOUNTER) {
			throw new RuleViolation("This consultation already has the most referrals allowed.");
		}
		ImagingOrder order = new ImagingOrder(UUID.randomUUID(), encounterId, encounter.patientId(), encounter.subjectId(),
				encounter.subjectPublicId(), facilityId, examinationId, actor.userId(), staff.professionalId(),
				staff.displayName(), clock.instant(), false, null, null, List.of());
		repository.insertOrder(order);
		record("IMAGING_ORDER_PLACED", actor, "imagingOrder", order.id(), Map.of("facility", facilityId.toString()));
		return view(order, Reader.CLINICIAN);
	}

	@Transactional(value = "radiologyTx", readOnly = true)
	public ImagingOrderList forEncounter(UUID encounterId) {
		Actor actor = CurrentActor.require();
		var access = encounters.find(actor, encounterId).orElseThrow(() -> new NotFound("Consultation not found."));
		Reader reader = access.responsibleProfessional() ? Reader.CLINICIAN : Reader.PATIENT;
		List<ImagingOrderView> items = repository.ofEncounter(encounterId).stream().map(o -> view(o, reader)).toList();
		record("IMAGING_REPORTS_READ", actor, "encounter", encounterId, Map.of("reader", reader.name()));
		return new ImagingOrderList(items);
	}

	@Transactional("radiologyTx")
	public ImagingOrderView cancel(UUID orderId) {
		Actor actor = CurrentActor.require();
		referrer(actor, orderId);
		repository.lock(orderId);
		ImagingOrder order = referrer(actor, orderId);
		if (order.cancelled() || order.performedAt() != null) {
			throw new RuleViolation("This referral can no longer be cancelled.");
		}
		repository.cancel(orderId, actor.userId(), clock.instant());
		record("IMAGING_ORDER_CANCELLED", actor, "imagingOrder", orderId, Map.of());
		return view(found(orderId), Reader.CLINICIAN);
	}

	/** The referring clinician says they have seen a critical report; only then does the patient see it. */
	@Transactional("radiologyTx")
	public ImagingOrderView acknowledge(UUID orderId, int version) {
		Actor actor = CurrentActor.require();
		referrer(actor, orderId);
		repository.lock(orderId);
		ImagingOrder order = referrer(actor, orderId);
		var report = order.reports().stream().filter(r -> r.version() == version && r.critical()).findFirst()
				.orElseThrow(() -> new RuleViolation("There is no critical report of that version to acknowledge."));
		if (report.acknowledgedAt() == null) {
			repository.acknowledge(orderId, version, actor.userId(), clock.instant());
			record("IMAGING_CRITICAL_ACKNOWLEDGED", actor, "imagingOrder", orderId, Map.of());
			// Only an acknowledgement of the report now in force releases something new to the patient.
			if (version == order.reports().size()) {
				tellPatient(order);
			}
		}
		return view(found(orderId), Reader.CLINICIAN);
	}

	// ---- the patient ----

	@Transactional(value = "radiologyTx", readOnly = true)
	public ImagingOrderList mine() {
		Actor actor = CurrentActor.require();
		var patient = patients.findByUser(actor.userId()).orElseThrow(RadiologyService::denied);
		List<ImagingOrderView> items = repository.ofPatient(patient.patientId(), 50).stream()
				.filter(o -> o.subjectId().equals(patient.patientId())
						|| patients.findDependant(patient.patientId(), o.subjectId()).isPresent())
				.map(o -> view(o, Reader.PATIENT)).toList();
		record("IMAGING_REPORTS_READ", actor, "patient", patient.patientId(), Map.of("reader", "PATIENT"));
		return new ImagingOrderList(items);
	}

	// ---- the centre ----

	/** Where this person is approved to do radiology work; empty when nowhere. */
	@Transactional(value = "radiologyTx", readOnly = true)
	public ImagingWorkplaceList workplaces() {
		Actor actor = CurrentActor.require();
		var staff = staff(actor, Permission.IMAGING_ORDER_READ, Permission.IMAGING_REPORT);
		return new ImagingWorkplaceList(facilities.approvedFacilitiesOf(staff.professionalId()).stream()
				.filter(f -> f.services().containsKey(ServiceFamily.RADIOLOGY))
				.map(f -> new ImagingWorkplace(f.id(), f.name(), f.addressText())).toList());
	}

	@Transactional(value = "radiologyTx", readOnly = true, isolation = Isolation.REPEATABLE_READ)
	public ImagingOrderList queue(UUID facilityId) {
		Actor actor = CurrentActor.require();
		var staff = staff(actor, Permission.IMAGING_ORDER_READ, Permission.IMAGING_REPORT);
		if (!worksAt(staff, facilityId)) {
			throw new NotFound("Radiology centre not found.");
		}
		Reader reader = staff.holds(Permission.IMAGING_REPORT) ? Reader.REPORTER : Reader.RADIOGRAPHER;
		List<ImagingOrderView> items = repository.workQueue(facilityId, QUEUE_OPEN, QUEUE_FINISHED).stream()
				.map(o -> view(o, reader)).toList();
		record("IMAGING_QUEUE_READ", actor, "facility", facilityId, Map.of("count", String.valueOf(items.size())));
		return new ImagingOrderList(items);
	}

	@Transactional("radiologyTx")
	public ImagingOrderView schedule(UUID orderId, Instant when) {
		Actor actor = CurrentActor.require();
		ImagingOrder order = atMyCentre(actor, orderId, Permission.IMAGING_PERFORM).order();
		Instant now = clock.instant();
		if (when == null || when.isBefore(now) || when.isAfter(now.plus(Duration.ofDays(180)))) {
			throw new RuleViolation("Choose a time within the next 180 days.");
		}
		if (order.performedAt() != null) {
			throw new RuleViolation("This examination has already been performed.");
		}
		repository.schedule(orderId, when, actor.userId(), now);
		record("IMAGING_SCHEDULED", actor, "imagingOrder", orderId, Map.of());
		return view(found(orderId), Reader.RADIOGRAPHER);
	}

	@Transactional("radiologyTx")
	public ImagingOrderView perform(UUID orderId, boolean confirmsSafetyScreening) {
		Actor actor = CurrentActor.require();
		atMyCentre(actor, orderId, Permission.IMAGING_PERFORM);
		if (!confirmsSafetyScreening) {
			throw new RuleViolation("Confirm that the safety screening was done.");
		}
		if (!repository.perform(orderId, actor.userId(), clock.instant())) {
			throw new RuleViolation("This examination has already been performed.");
		}
		record("IMAGING_PERFORMED", actor, "imagingOrder", orderId, Map.of("safetyScreening", "CONFIRMED"));
		return view(found(orderId), Reader.RADIOGRAPHER);
	}

	/** Writing a report signs it. A later version is a correction and carries its reason. */
	@Transactional("radiologyTx")
	public ImagingOrderView report(UUID orderId, ReportContent content, boolean critical, String correctionReason) {
		Actor actor = CurrentActor.require();
		var work = atMyCentre(actor, orderId, Permission.IMAGING_REPORT);
		ImagingOrder order = work.order();
		if (order.orderedBy().equals(actor.userId())) {
			throw new RuleViolation("Someone else must report on an examination you requested.");
		}
		if (order.performedAt() == null) {
			throw new RuleViolation("The examination has not been performed.");
		}
		int version = order.reports().size() + 1;
		if (version > 10) {
			throw new RuleViolation("This report has been corrected too many times.");
		}
		if ((version > 1) != (correctionReason != null)) {
			throw new RuleViolation("Give a correction reason when, and only when, replacing a report.");
		}
		String reason = correctionReason == null ? null : known(CORRECTIONS, correctionReason);
		if (content.studyId() == null || !STUDY_ID.matcher(content.studyId()).matches()) {
			throw new RuleViolation("The study identifier has letters, digits, '.', '_' or '-' only.");
		}
		ReportContent checked = new ReportContent(content.studyId(), clinical(content.findings(), 1, 8000, "findings"),
				clinical(content.conclusion(), 1, 2000, "conclusion"));
		repository.insertReport(orderId, version,
				cipher.encrypt(JSON.writeValueAsString(checked), context(orderId, version)), critical, reason, actor.userId(),
				work.staff().displayName(), clock.instant());
		record("IMAGING_REPORTED", actor, "imagingOrder", orderId,
				Map.of("version", String.valueOf(version), "critical", String.valueOf(critical)));
		announceReport(found(orderId), critical);
		return view(found(orderId), Reader.REPORTER);
	}

	// ---- notifications and escalation (docs/security/PHASE7D_THREAT_MODEL.md) ----

	/** A critical report goes to the clinician alone until acknowledged; otherwise both are told it is ready. */
	private void announceReport(ImagingOrder order, boolean critical) {
		notify(critical ? "IMAGING_RESULT_CRITICAL" : "IMAGING_RESULT_READY", order.orderedBy(), order.id());
		if (!critical) {
			tellPatient(order);
		}
	}

	private void tellPatient(ImagingOrder order) {
		account(order.patientId(), order.subjectId()).ifPresent(user -> notify("IMAGING_RESULT_READY", user, order.id()));
	}

	/**
	 * Raises each overdue critical report once per level: to the clinician who asked for it, and to whoever signed it so
	 * that they can telephone. Returns how many were raised.
	 */
	@Transactional("radiologyTx")
	public int escalateOverdue(Instant now) {
		int raised = 0;
		Instant before = now.minus(Duration.ofMinutes(escalationMinutes));
		for (var due : repository.overdueCriticals(before, escalationLevels, 100)) {
			repository.lock(due.orderId());
			boolean stillOpen = found(due.orderId()).reports().stream()
					.anyMatch(r -> r.version() == due.version() && r.acknowledgedAt() == null);
			if (stillOpen && repository.recordEscalation(due.orderId(), due.version(), due.level() + 1, now)) {
				notify("IMAGING_RESULT_CRITICAL", due.orderedBy(), due.orderId());
				notify("IMAGING_CRITICAL_UNACKNOWLEDGED", due.releasedBy(), due.orderId());
				audit.record(AuditEntry.of("IMAGING_CRITICAL_ESCALATED", AuditOutcome.SUCCESS, null, "imagingOrder",
						due.orderId().toString(), Map.of("level", String.valueOf(due.level() + 1))));
				raised++;
			}
		}
		return raised;
	}

	/** The clinician's own unacknowledged critical reports. */
	@Transactional(value = "radiologyTx", readOnly = true)
	public ImagingOrderList awaitingAcknowledgement() {
		Actor actor = CurrentActor.require();
		staff(actor, Permission.IMAGING_ORDER_PLACE);
		List<ImagingOrder> orders = repository.awaitingAcknowledgement(actor.userId(), CRITICAL_LIST_LIMIT).stream()
				.filter(o -> encounters.find(actor, o.encounterId()).filter(EncounterAccess::responsibleProfessional)
						.isPresent())
				.toList();
		record("IMAGING_REPORTS_READ", actor, "professional", actor.userId(), Map.of("reader", "CLINICIAN"));
		// The list shows reports of several patients: each consultation shown is recorded, as when opened on its own.
		orders.stream().map(ImagingOrder::encounterId).distinct().forEach(encounterId -> record("IMAGING_REPORTS_READ",
				actor, "encounter", encounterId, Map.of("reader", "CLINICIAN", "via", "CRITICAL_LIST")));
		return new ImagingOrderList(orders.stream().map(o -> view(o, Reader.CLINICIAN)).toList());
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

	/** A radiographer sees the work, not the report. */
	private enum Reader {
		CLINICIAN, PATIENT, RADIOGRAPHER, REPORTER
	}

	private record Staff(UUID professionalId, String displayName, String professionCode) {

		boolean holds(Permission permission) {
			return AccessMatrix.of("PROFESSION:" + professionCode).contains(permission);
		}
	}

	private record Work(Staff staff, ImagingOrder order) {
	}

	/** A verified professional whose profession holds one of the rights. */
	private Staff staff(Actor actor, Permission... anyOf) {
		var ref = professionals.findByUser(actor.userId()).orElseThrow(RadiologyService::denied);
		var current = catalogue.findDiscoverable(List.of(ref.professionalId()), null).stream().findFirst()
				.orElseThrow(RadiologyService::denied);
		Staff staff = new Staff(current.professionalId(), current.displayName(), current.professionCode());
		for (Permission permission : anyOf) {
			if (staff.holds(permission)) {
				return staff;
			}
		}
		throw denied();
	}

	private boolean worksAt(Staff staff, UUID facilityId) {
		return centre(facilityId).isPresent() && facilities.isApprovedAffiliate(facilityId, staff.professionalId());
	}

	/** Locks the order, then checks: staff of another centre are told there is no such order. */
	private Work atMyCentre(Actor actor, UUID orderId, Permission permission) {
		Staff staff = staff(actor, permission);
		repository.findOrder(orderId).filter(o -> worksAt(staff, o.facilityId()))
				.orElseThrow(() -> new NotFound("Referral not found."));
		repository.lock(orderId);
		ImagingOrder order = found(orderId);
		if (order.cancelled()) {
			throw new RuleViolation("This referral was cancelled.");
		}
		return new Work(staff, order);
	}

	private ImagingOrder referrer(Actor actor, UUID orderId) {
		return repository.findOrder(orderId)
				.filter(o -> encounters.find(actor, o.encounterId()).filter(EncounterAccess::responsibleProfessional)
						.isPresent())
				.orElseThrow(() -> new NotFound("Referral not found."));
	}

	private ImagingOrder found(UUID id) {
		return repository.findOrder(id).orElseThrow(() -> new NotFound("Referral not found."));
	}

	private Optional<VerifiedFacility> centre(UUID facilityId) {
		return facilities.verifiedFacility(facilityId).filter(f -> f.services().containsKey(ServiceFamily.RADIOLOGY));
	}

	private Examination examination(UUID id) {
		return repository.findExamination(id).orElseThrow(() -> new NotFound("Examination not found."));
	}

	private static String text(String value, int min, int max, String what) {
		return sized(PlainText.check(required(value, what)), min, max, what);
	}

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

	private static String known(List<String> values, String value) {
		if (value == null || !values.contains(value)) {
			throw new RuleViolation("That is not one of the known values.");
		}
		return value;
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

	private static String context(UUID orderId, int version) {
		return "radiology.report|" + orderId + "|" + version;
	}

	private void record(String action, Actor actor, String targetType, UUID target, Map<String, String> detail) {
		audit.record(AuditEntry.of(action, AuditOutcome.SUCCESS, actor.userId(), targetType, target.toString(), detail));
	}

	private static ExaminationView view(Examination e) {
		return new ExaminationView(e.id(), e.code(), e.name(), e.modality(), e.preparation(), e.status());
	}

	/** The patient does not see a critical report until the clinician has acknowledged it. */
	private ImagingOrderView view(ImagingOrder o, Reader reader) {
		ImagingOrder.Report latest = o.reports().isEmpty() ? null : o.reports().getLast();
		boolean hidden = latest == null || reader == Reader.RADIOGRAPHER
				|| reader == Reader.PATIENT && latest.critical() && latest.acknowledgedAt() == null;
		String status = o.status();
		if (reader == Reader.PATIENT && hidden && "REPORTED".equals(status)) {
			status = "PERFORMED";
		}
		ImagingReportView report = hidden ? null
				: new ImagingReportView(latest.version(),
						JSON.readValue(cipher.decrypt(latest.contentEnc(), context(o.id(), latest.version())),
								ReportContent.class),
						latest.critical(), latest.acknowledgedAt() != null, latest.correctionReason(), latest.reporterName(),
						latest.reportedAt());
		return new ImagingOrderView(o.id(), o.encounterId(), o.facilityId(),
				facilities.verifiedFacility(o.facilityId()).map(VerifiedFacility::name).orElse(null), o.patientPublicId(),
				o.clinicianName(), view(examination(o.examinationId())), status, o.createdAt(), o.scheduledFor(),
				o.performedAt(), report);
	}
}
