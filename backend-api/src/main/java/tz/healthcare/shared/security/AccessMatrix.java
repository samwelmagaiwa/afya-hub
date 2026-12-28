package tz.healthcare.shared.security;

import static tz.healthcare.shared.security.Permission.*;

import java.util.ArrayList;
import java.util.EnumSet;
import java.util.LinkedHashMap;
import java.util.List;
import java.util.Map;
import java.util.Set;

/**
 * Who holds which permission. The one table behind every role (HCP-PRD-001 section 5, HCP-ARCH-003 section 12).
 *
 * <p>It is keyed by plain names so this package does not depend on any module. Four kinds of holder:
 * {@code PLATFORM:<role>}, {@code PROFESSION:<profession>}, {@code FACILITY:<member role>} and {@code PATIENT}.
 * Default deny: a holder that is not in the table has no rights. A test fails the build if a role, profession or
 * facility role exists in code without an entry here, and others pin the rules that must never drift (no platform role
 * touches clinical data, only a laboratorian authorises results, and so on).
 *
 * <p>Rights on patient data also need a care relationship. That is checked by the endpoint that serves the data, not
 * by holding the permission (see {@link Permission.Scope}).
 */
public final class AccessMatrix {

	private static final Map<String, Set<Permission>> TABLE = new LinkedHashMap<>();

	static {
		// ---- Platform roles (held in the database, valid only with a second factor) --------------------------------
		TABLE.put("PLATFORM:SUPER_ADMIN", set(ADMIN_TIER_MANAGE, USER_ACCOUNT_MANAGE));
		TABLE.put("PLATFORM:PLATFORM_ADMIN", set(USER_ACCOUNT_MANAGE, PAYMENT_OPS_VIEW, REFUND_DECIDE, PAYMENT_EXCEPTION_RESOLVE, PAYOUT_DECIDE));
		TABLE.put("PLATFORM:VERIFICATION_OFFICER", set(PROFESSIONAL_VERIFY, FACILITY_VERIFY));
		TABLE.put("PLATFORM:CLINICAL_REVIEWER", set(CLINICAL_SAFETY_REVIEW, SERVICE_CATALOGUE_AUTHOR, SERVICE_CATALOGUE_APPROVE));
		TABLE.put("PLATFORM:SUPPORT_AGENT", set(SUPPORT_CASE_HANDLE, PAYMENT_OPS_VIEW, REFUND_REQUEST, PAYOUT_REVIEW));
		TABLE.put("PLATFORM:COMPLIANCE_OFFICER", set(AUDIT_READ, ACCESS_REVIEW));
		TABLE.put("PLATFORM:DPO_SECURITY_OFFICER", set(AUDIT_READ, ACCESS_REVIEW, PRIVACY_REQUEST_MANAGE, INCIDENT_MANAGE));

		// ---- Patient: own records only -----------------------------------------------------------------------------
		TABLE.put("PATIENT", set(DISCOVERY_SEARCH, PATIENT_PROFILE_MANAGE, DEPENDANT_MANAGE, CONSENT_MANAGE, PATIENT_RECORD_READ_OWN,
				BOOKING_MANAGE_OWN, PAYMENT_MANAGE_OWN, FOLLOW_UP_RESPOND_OWN,
				PRESCRIPTION_SHARE_OWN, TELECONSULT_JOIN_OWN));

		// ---- Professions: every verified professional manages their own working life; the rest differs ---------------
		TABLE.put("PROFESSION:MEDICAL_PRACTITIONER", professional(PATIENT_RECORD_READ_ASSIGNED, ENCOUNTER_DOCUMENT,
				PRESCRIBE, LAB_ORDER_PLACE, IMAGING_ORDER_PLACE, IMAGING_REPORT,
				FOLLOW_UP_MANAGE, TELECONSULT_CONDUCT));
		TABLE.put("PROFESSION:DENTIST", professional(PATIENT_RECORD_READ_ASSIGNED, ENCOUNTER_DOCUMENT, PRESCRIBE,
				LAB_ORDER_PLACE, IMAGING_ORDER_PLACE, FOLLOW_UP_MANAGE, TELECONSULT_CONDUCT));
		TABLE.put("PROFESSION:NURSE", professional(PATIENT_RECORD_READ_ASSIGNED, ENCOUNTER_DOCUMENT,
				NURSING_PROCEDURE_PERFORM, FOLLOW_UP_MANAGE));
		TABLE.put("PROFESSION:MIDWIFE", professional(PATIENT_RECORD_READ_ASSIGNED, ENCOUNTER_DOCUMENT,
				NURSING_PROCEDURE_PERFORM, FOLLOW_UP_MANAGE));
		TABLE.put("PROFESSION:PHARMACIST", professional(PRESCRIPTION_READ_FOR_DISPENSING, DISPENSE));
		TABLE.put("PROFESSION:PHYSIOTHERAPIST", professional(PATIENT_RECORD_READ_ASSIGNED, ENCOUNTER_DOCUMENT,
				PHYSIOTHERAPY_TREAT, FOLLOW_UP_MANAGE, TELECONSULT_CONDUCT));
		TABLE.put("PROFESSION:LABORATORY_PRACTITIONER", professional(LAB_ORDER_READ, LAB_SPECIMEN_HANDLE,
				LAB_TEST_PERFORM, LAB_RESULT_AUTHORISE));
		TABLE.put("PROFESSION:LABORATORY_TECHNICIAN", professional(LAB_ORDER_READ, LAB_SPECIMEN_HANDLE,
				LAB_TEST_PERFORM));
		TABLE.put("PROFESSION:RADIOGRAPHER", professional(IMAGING_ORDER_READ, IMAGING_PERFORM));

		// ---- Facility roles: valid only inside the facility of the membership --------------------------------------
		TABLE.put("FACILITY:OWNER", set(DISCOVERY_SEARCH, FACILITY_VIEW, FACILITY_PROFILE_UPDATE, FACILITY_LICENCE_SUBMIT,
				FACILITY_BRANCH_MANAGE, FACILITY_AFFILIATION_DECIDE, FACILITY_STAFF_MANAGE, FACILITY_ADMIN_MANAGE,
				FACILITY_CHECK_IN, FACILITY_STOCK_UPDATE));
		TABLE.put("FACILITY:ADMIN", set(DISCOVERY_SEARCH, FACILITY_VIEW, FACILITY_PROFILE_UPDATE, FACILITY_LICENCE_SUBMIT,
				FACILITY_BRANCH_MANAGE, FACILITY_AFFILIATION_DECIDE, FACILITY_STAFF_MANAGE, FACILITY_CHECK_IN,
				FACILITY_STOCK_UPDATE));
		TABLE.put("FACILITY:STAFF", set(DISCOVERY_SEARCH, FACILITY_VIEW, FACILITY_CHECK_IN, FACILITY_STOCK_UPDATE));
	}

	private AccessMatrix() {
	}

	private static Set<Permission> set(Permission... permissions) {
		Set<Permission> out = EnumSet.noneOf(Permission.class);
		out.addAll(List.of(permissions));
		return out;
	}

	private static Set<Permission> professional(Permission... specific) {
		Set<Permission> out = set(DISCOVERY_SEARCH, PROFESSIONAL_PROFILE_MANAGE, AFFILIATION_REQUEST,
				AVAILABILITY_MANAGE, APPOINTMENT_MANAGE_ASSIGNED, EARNINGS_VIEW_OWN, PAYOUT_MANAGE_OWN);
		out.addAll(List.of(specific));
		return out;
	}

	/** The permissions held by an entry, or none if it is not in the table (default deny). */
	public static Set<Permission> of(String holder) {
		Set<Permission> found = TABLE.get(holder);
		return found == null ? Set.of() : Set.copyOf(found);
	}

	public static Set<Permission> ofPlatformRole(Role role) {
		return of("PLATFORM:" + role.name());
	}

	public static Set<Permission> ofFacilityRole(String memberRole) {
		return of("FACILITY:" + memberRole);
	}

	public static boolean facilityRoleHolds(String memberRole, Permission permission) {
		return ofFacilityRole(memberRole).contains(permission);
	}

	/** Every holder in the table, in the order they are declared. */
	public static List<String> holders() {
		return new ArrayList<>(TABLE.keySet());
	}
}
