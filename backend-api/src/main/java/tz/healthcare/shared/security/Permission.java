package tz.healthcare.shared.security;

/**
 * Everything a person may be allowed to do on the platform, named once. A role, profession or facility role is only a
 * bundle of these (see {@link AccessMatrix}). Endpoints check a permission, never a role name, so a right is granted
 * or withdrawn in one place.
 *
 * <p>{@link Scope} says what else must be true besides holding the permission. A permission on patient data is never
 * {@code GLOBAL}: holding a profession is not a licence to open every record (HCP-PRD-001 section 23.2).
 */
public enum Permission {

	// ---- Platform administration -------------------------------------------------------------------------------
	/** Grant, remove and suspend the admin tier (super admin and admin). */
	ADMIN_TIER_MANAGE(Scope.GLOBAL, false),
	/** Grant and remove the other staff roles, suspend and reactivate ordinary accounts, look accounts up. */
	USER_ACCOUNT_MANAGE(Scope.GLOBAL, false),
	/** Handle support cases about accounts and bookings; no clinical content. */
	SUPPORT_CASE_HANDLE(Scope.GLOBAL, false),
	/** Read payments, refunds, disputes and reconciliation exceptions as ids, amounts and states; no payer identity. */
	PAYMENT_OPS_VIEW(Scope.GLOBAL, false),
	/** Ask for a refund. Another person must approve it. */
	REFUND_REQUEST(Scope.GLOBAL, false),
	/** Approve or reject a refund someone else asked for. */
	REFUND_DECIDE(Scope.GLOBAL, false),
	/** Close a reconciliation exception with a note. */
	PAYMENT_EXCEPTION_RESOLVE(Scope.GLOBAL, false),
	/** A professional sets their own payout number, asks for a payout and cancels it. */
	PAYOUT_MANAGE_OWN(Scope.OWN, false),
	/** Review a payout request and recommend or reject it. Not the same person as the one who approves. */
	PAYOUT_REVIEW(Scope.GLOBAL, false),
	/** Approve or reject a reviewed payout request. Not the reviewer. */
	PAYOUT_DECIDE(Scope.GLOBAL, false),

	// ---- Verification and governance ---------------------------------------------------------------------------
	PROFESSIONAL_VERIFY(Scope.GLOBAL, false),
	FACILITY_VERIFY(Scope.GLOBAL, false),
	/** Review clinical safety escalations, protocols and complaints, with a documented purpose. */
	CLINICAL_SAFETY_REVIEW(Scope.PURPOSE, true),
	/** Write and edit a draft nursing procedure definition. Clinical reviewers only; the content is public once published. */
	SERVICE_CATALOGUE_AUTHOR(Scope.GLOBAL, false),
	/** Publish or retire a procedure definition. Never the person who wrote it. */
	SERVICE_CATALOGUE_APPROVE(Scope.GLOBAL, false),
	AUDIT_READ(Scope.GLOBAL, false),
	ACCESS_REVIEW(Scope.GLOBAL, false),
	PRIVACY_REQUEST_MANAGE(Scope.GLOBAL, false),
	INCIDENT_MANAGE(Scope.GLOBAL, false),

	// ---- Discovery: any signed-in person looking for care or for a place to work -----------------------------------
	/** Search verified facilities and professionals near a place. Public facts only. */
	DISCOVERY_SEARCH(Scope.GLOBAL, false),

	// ---- Patient: own data only --------------------------------------------------------------------------------
	PATIENT_PROFILE_MANAGE(Scope.OWN, false),
	DEPENDANT_MANAGE(Scope.OWN, false),
	CONSENT_MANAGE(Scope.OWN, false),
	PATIENT_RECORD_READ_OWN(Scope.OWN, true),
	/** Answer a follow-up questionnaire for oneself or a dependant (docs/security/PHASE7A_THREAT_MODEL.md F2). */
	FOLLOW_UP_RESPOND_OWN(Scope.OWN, true),
	/** Share one of their own (or a dependant's) prescriptions with a pharmacy (docs/security/PHASE6A_THREAT_MODEL.md D1). */
	PRESCRIPTION_SHARE_OWN(Scope.OWN, true),
	BOOKING_MANAGE_OWN(Scope.OWN, false),
	PAYMENT_MANAGE_OWN(Scope.OWN, false),
	/** Join the video visit of one's own appointment, or of a dependant's (docs/security/PHASE6D_THREAT_MODEL.md T3). */
	TELECONSULT_JOIN_OWN(Scope.OWN, true),

	// ---- Professional: own profile and working life -------------------------------------------------------------
	PROFESSIONAL_PROFILE_MANAGE(Scope.OWN, false),
	AFFILIATION_REQUEST(Scope.OWN, false),
	AVAILABILITY_MANAGE(Scope.OWN, false),
	/** Accept or decline, cancel and record the outcome of appointments assigned to the professional. */
	APPOINTMENT_MANAGE_ASSIGNED(Scope.CARE_RELATIONSHIP, false),
	EARNINGS_VIEW_OWN(Scope.OWN, false),

	// ---- Professional: clinical actions, always tied to a care relationship ---------------------------------------
	PATIENT_RECORD_READ_ASSIGNED(Scope.CARE_RELATIONSHIP, true),
	ENCOUNTER_DOCUMENT(Scope.CARE_RELATIONSHIP, true),
	PRESCRIBE(Scope.CARE_RELATIONSHIP, true),
	/** The prescription and the minimum dispensing context for an order, not the full history. */
	PRESCRIPTION_READ_FOR_DISPENSING(Scope.CARE_RELATIONSHIP, true),
	DISPENSE(Scope.CARE_RELATIONSHIP, true),
	/** Open a care episode for an encounter, schedule follow-ups, review the answers (docs/security/PHASE7A_THREAT_MODEL.md F1). */
	FOLLOW_UP_MANAGE(Scope.CARE_RELATIONSHIP, true),
	/** Hold the video visit of an appointment assigned to oneself (PHASE6D T3). */
	TELECONSULT_CONDUCT(Scope.CARE_RELATIONSHIP, true),
	NURSING_PROCEDURE_PERFORM(Scope.CARE_RELATIONSHIP, true),
	PHYSIOTHERAPY_TREAT(Scope.CARE_RELATIONSHIP, true),
	/** Refer a patient for tests from one's own consultation. */
	LAB_ORDER_PLACE(Scope.CARE_RELATIONSHIP, true),
	LAB_ORDER_READ(Scope.CARE_RELATIONSHIP, true),
	LAB_SPECIMEN_HANDLE(Scope.CARE_RELATIONSHIP, true),
	LAB_TEST_PERFORM(Scope.CARE_RELATIONSHIP, true),
	LAB_RESULT_AUTHORISE(Scope.CARE_RELATIONSHIP, true),
	/** Refer a patient for imaging from one's own consultation. */
	IMAGING_ORDER_PLACE(Scope.CARE_RELATIONSHIP, true),
	IMAGING_ORDER_READ(Scope.CARE_RELATIONSHIP, true),
	IMAGING_PERFORM(Scope.CARE_RELATIONSHIP, true),
	IMAGING_REPORT(Scope.CARE_RELATIONSHIP, true),

	// ---- Facility: tied to a membership of that facility ---------------------------------------------------------
	FACILITY_VIEW(Scope.FACILITY, false),
	FACILITY_PROFILE_UPDATE(Scope.FACILITY, false),
	FACILITY_LICENCE_SUBMIT(Scope.FACILITY, false),
	FACILITY_BRANCH_MANAGE(Scope.FACILITY, false),
	FACILITY_AFFILIATION_DECIDE(Scope.FACILITY, false),
	FACILITY_STAFF_MANAGE(Scope.FACILITY, false),
	/** Add and remove facility admins, and hand over ownership. */
	FACILITY_ADMIN_MANAGE(Scope.FACILITY, false),
	FACILITY_CHECK_IN(Scope.FACILITY, false),
	FACILITY_STOCK_UPDATE(Scope.FACILITY, false);

	/** What must hold besides having the permission. */
	public enum Scope {
		/** Anyone who holds the permission (platform staff). */
		GLOBAL,
		/** Only the person's own records. */
		OWN,
		/** Only the facility the person is a member of. */
		FACILITY,
		/** Only a patient the person is assigned to treat or serve (appointment, encounter, order). */
		CARE_RELATIONSHIP,
		/** Only with a recorded purpose, reviewed afterwards. */
		PURPOSE
	}

	private final Scope scope;
	private final boolean clinical;

	Permission(Scope scope, boolean clinical) {
		this.scope = scope;
		this.clinical = clinical;
	}

	public Scope scope() {
		return scope;
	}

	/** True if the permission touches patient health information or a clinical action. */
	public boolean clinical() {
		return clinical;
	}
}
