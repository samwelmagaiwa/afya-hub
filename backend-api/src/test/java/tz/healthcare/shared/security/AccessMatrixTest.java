package tz.healthcare.shared.security;

import static org.assertj.core.api.Assertions.assertThat;
import static tz.healthcare.shared.security.Permission.*;

import java.util.Arrays;
import java.util.List;
import java.util.Set;
import java.util.stream.Stream;

import org.junit.jupiter.api.Test;

import tz.healthcare.modules.facility.domain.enums.MemberRole;
import tz.healthcare.modules.professional.domain.enums.Profession;

/**
 * The rights table cannot drift (docs/security/ROLES_THREAT_MODEL.md, R1 to R9, A4 to A7). Each assertion is a rule
 * from the product or clinical specification that must keep holding when someone adds a role or a permission.
 */
class AccessMatrixTest {

	private static List<String> platform() {
		return Arrays.stream(Role.values()).map(r -> "PLATFORM:" + r.name()).toList();
	}

	private static List<String> professions() {
		return Arrays.stream(Profession.values()).map(p -> "PROFESSION:" + p.name()).toList();
	}

	private static List<String> facility() {
		return Arrays.stream(MemberRole.values()).map(r -> "FACILITY:" + r.name()).toList();
	}

	private static List<String> holdersOf(Permission permission) {
		return AccessMatrix.holders().stream().filter(h -> AccessMatrix.of(h).contains(permission)).toList();
	}

	@Test
	void everyRoleProfessionAndFacilityRole_hasAnEntry_soNothingIsLeftToChance() {
		for (String holder : Stream.of(platform(), professions(), facility(), List.of("PATIENT"))
				.flatMap(List::stream).toList()) {
			assertThat(AccessMatrix.holders()).as("entry for " + holder).contains(holder);
			assertThat(AccessMatrix.of(holder)).as("rights of " + holder).isNotEmpty();
		}
	}

	@Test
	void theTableHasNoEntryForSomethingThatDoesNotExist() {
		for (String holder : AccessMatrix.holders()) {
			boolean known = platform().contains(holder) || professions().contains(holder)
					|| facility().contains(holder) || holder.equals("PATIENT");
			assertThat(known).as(holder + " is a real role").isTrue();
		}
	}

	@Test
	void anUnknownHolder_hasNoRights_defaultDeny() {
		assertThat(AccessMatrix.of("PLATFORM:GOD_MODE")).isEmpty();
		assertThat(AccessMatrix.of("")).isEmpty();
		assertThat(AccessMatrix.of("PROFESSION:WIZARD")).isEmpty();
	}

	@Test
	void noPlatformRole_touchesPatientDataOrClinicalActions_exceptTheDocumentedClinicalReview() {
		for (Role role : Role.values()) {
			for (Permission p : AccessMatrix.ofPlatformRole(role)) {
				if (p.clinical()) {
					assertThat(role).as(role + " holds " + p).isEqualTo(Role.CLINICAL_REVIEWER);
					assertThat(p).isEqualTo(CLINICAL_SAFETY_REVIEW);
					assertThat(p.scope()).isEqualTo(Permission.Scope.PURPOSE);
				}
			}
		}
	}

	@Test
	void theSuperAdmin_managesTheAdminTier_andNothingElse() {
		assertThat(AccessMatrix.ofPlatformRole(Role.SUPER_ADMIN)).containsExactlyInAnyOrder(ADMIN_TIER_MANAGE,
				USER_ACCOUNT_MANAGE);
		assertThat(holdersOf(ADMIN_TIER_MANAGE)).containsExactly("PLATFORM:SUPER_ADMIN");
		assertThat(AccessMatrix.ofPlatformRole(Role.PLATFORM_ADMIN)).doesNotContain(ADMIN_TIER_MANAGE);
	}

	@Test
	void auditAndVerificationRights_areNotHeldByAdministrators() {
		for (Permission p : List.of(AUDIT_READ, PROFESSIONAL_VERIFY, FACILITY_VERIFY, PRIVACY_REQUEST_MANAGE)) {
			assertThat(holdersOf(p)).as(p.name()).doesNotContain("PLATFORM:SUPER_ADMIN", "PLATFORM:PLATFORM_ADMIN");
		}
	}

	@Test
	void onlyADoctorOrDentist_prescribes() {
		assertThat(holdersOf(PRESCRIBE)).containsExactlyInAnyOrder("PROFESSION:MEDICAL_PRACTITIONER",
				"PROFESSION:DENTIST");
	}

	@Test
	void onlyAPharmacist_dispenses_andSeesOnlyTheDispensingContext() {
		assertThat(holdersOf(DISPENSE)).containsExactly("PROFESSION:PHARMACIST");
		assertThat(AccessMatrix.of("PROFESSION:PHARMACIST")).doesNotContain(PATIENT_RECORD_READ_ASSIGNED, PRESCRIBE,
				ENCOUNTER_DOCUMENT);
		assertThat(holdersOf(PRESCRIPTION_READ_FOR_DISPENSING)).containsExactly("PROFESSION:PHARMACIST");
	}

	@Test
	void onlyALaboratorian_authorisesAResult_aTechnicianCannot() {
		assertThat(holdersOf(LAB_RESULT_AUTHORISE)).containsExactly("PROFESSION:LABORATORY_PRACTITIONER");
		assertThat(AccessMatrix.of("PROFESSION:LABORATORY_TECHNICIAN")).contains(LAB_SPECIMEN_HANDLE, LAB_TEST_PERFORM)
				.doesNotContain(LAB_RESULT_AUTHORISE);
	}

	@Test
	void laboratoryStaff_doNotSeeTheFullPatientHistory() {
		for (String lab : List.of("PROFESSION:LABORATORY_PRACTITIONER", "PROFESSION:LABORATORY_TECHNICIAN")) {
			assertThat(AccessMatrix.of(lab)).doesNotContain(PATIENT_RECORD_READ_ASSIGNED, PRESCRIBE, DISPENSE,
					ENCOUNTER_DOCUMENT);
		}
	}

	@Test
	void nursesMidwivesAndPhysiotherapists_neitherPrescribeNorDispense() {
		for (String who : List.of("PROFESSION:NURSE", "PROFESSION:MIDWIFE", "PROFESSION:PHYSIOTHERAPIST")) {
			assertThat(AccessMatrix.of(who)).as(who).doesNotContain(PRESCRIBE, DISPENSE, LAB_RESULT_AUTHORISE);
		}
		assertThat(AccessMatrix.of("PROFESSION:PHYSIOTHERAPIST")).contains(PHYSIOTHERAPY_TREAT);
		assertThat(holdersOf(NURSING_PROCEDURE_PERFORM)).containsExactlyInAnyOrder("PROFESSION:NURSE",
				"PROFESSION:MIDWIFE");
	}

	@Test
	void everyPermissionOnPatientHealthData_isScopedToARelationship_neverGlobal() {
		for (Permission p : Permission.values()) {
			if (p.clinical()) {
				assertThat(p.scope()).as(p.name()).isIn(Permission.Scope.OWN, Permission.Scope.CARE_RELATIONSHIP,
						Permission.Scope.PURPOSE);
			}
		}
	}

	@Test
	void aPatient_hasOnlyOwnScopedRights() {
		for (Permission p : AccessMatrix.of("PATIENT")) {
			if (p != DISCOVERY_SEARCH) {
				assertThat(p.scope()).as(p.name()).isEqualTo(Permission.Scope.OWN);
			}
		}
	}

	@Test
	void facilityRoles_narrowFromOwnerToAdminToStaff() {
		Set<Permission> owner = AccessMatrix.ofFacilityRole("OWNER");
		Set<Permission> admin = AccessMatrix.ofFacilityRole("ADMIN");
		Set<Permission> staff = AccessMatrix.ofFacilityRole("STAFF");
		assertThat(owner).containsAll(admin);
		assertThat(admin).containsAll(staff);
		assertThat(owner).contains(FACILITY_ADMIN_MANAGE);
		assertThat(admin).doesNotContain(FACILITY_ADMIN_MANAGE);
		assertThat(staff).doesNotContain(FACILITY_PROFILE_UPDATE, FACILITY_LICENCE_SUBMIT, FACILITY_STAFF_MANAGE,
				FACILITY_ADMIN_MANAGE);
		assertThat(holdersOf(FACILITY_ADMIN_MANAGE)).containsExactly("FACILITY:OWNER");
	}

	@Test
	void facilityRoles_holdOnlyFacilityPermissions() {
		for (String who : List.of("FACILITY:OWNER", "FACILITY:ADMIN", "FACILITY:STAFF")) {
			for (Permission p : AccessMatrix.of(who)) {
				if (p == DISCOVERY_SEARCH) {
					continue;
				}
				assertThat(p.scope()).as(who + " " + p).isEqualTo(Permission.Scope.FACILITY);
				assertThat(p.clinical()).as(who + " " + p).isFalse();
			}
		}
	}

	@Test
	void discoverySearch_isForPeopleLookingForCareOrWork_notForPlatformStaff_andIsNeverClinical() {
		assertThat(DISCOVERY_SEARCH.clinical()).isFalse();
		assertThat(holdersOf(DISCOVERY_SEARCH)).contains("PATIENT", "PROFESSION:MEDICAL_PRACTITIONER",
				"PROFESSION:PHARMACIST", "FACILITY:OWNER", "FACILITY:STAFF")
				.noneMatch(h -> h.startsWith("PLATFORM:"));
	}

	@Test
	void everyPermission_isHeldBySomeone_soNoneIsDeadOrForgotten() {
		for (Permission p : Permission.values()) {
			assertThat(holdersOf(p)).as(p.name()).isNotEmpty();
		}
	}

	@Test
	void managingAssignedAppointments_isHeldByEveryProfession_andByNothingElse() {
		assertThat(holdersOf(APPOINTMENT_MANAGE_ASSIGNED)).containsExactlyInAnyOrderElementsOf(professions());
		assertThat(APPOINTMENT_MANAGE_ASSIGNED.clinical()).isFalse();
		assertThat(APPOINTMENT_MANAGE_ASSIGNED.scope()).isEqualTo(Permission.Scope.CARE_RELATIONSHIP);
		assertThat(AccessMatrix.of("PATIENT")).doesNotContain(APPOINTMENT_MANAGE_ASSIGNED);
		assertThat(AccessMatrix.of("FACILITY:OWNER")).doesNotContain(APPOINTMENT_MANAGE_ASSIGNED);
	}
}
