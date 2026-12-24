package tz.healthcare.modules.pharmacy;

import static org.assertj.core.api.Assertions.assertThat;
import static org.springframework.test.web.servlet.request.MockMvcRequestBuilders.get;
import static org.springframework.test.web.servlet.request.MockMvcRequestBuilders.post;
import static org.springframework.test.web.servlet.result.MockMvcResultMatchers.jsonPath;
import static org.springframework.test.web.servlet.result.MockMvcResultMatchers.status;

import java.util.UUID;

import org.junit.jupiter.api.Test;

/** Who may do what. Every refusal is checked to leave nothing behind. */
class PharmacySecurityIT extends PharmacyTestBase {

	@Test
	void withoutASignInEveryRouteIs401() throws Exception {
		String id = UUID.randomUUID().toString();
		mvc.perform(json(post("/api/v1/pharmacy-shares"), "{}")).andExpect(status().isUnauthorized());
		mvc.perform(get("/api/v1/patients/me/pharmacy-shares")).andExpect(status().isUnauthorized());
		mvc.perform(post("/api/v1/pharmacy-shares/" + id + "/revocation")).andExpect(status().isUnauthorized());
		mvc.perform(get("/api/v1/pharmacies/" + id + "/prescription-shares")).andExpect(status().isUnauthorized());
		mvc.perform(get("/api/v1/pharmacy-shares/" + id)).andExpect(status().isUnauthorized());
		mvc.perform(json(post("/api/v1/pharmacy-shares/" + id + "/dispensings"), give(1))).andExpect(status().isUnauthorized());
		mvc.perform(json(post("/api/v1/pharmacy-shares/" + id + "/rejection"), "{\"reason\":\"OTHER\"}"))
				.andExpect(status().isUnauthorized());
	}

	@Test
	void anotherPatientCannotShareSeeOrWithdraw() throws Exception {
		Script s = script();
		Counter c = counter();
		String stranger = patient();
		share(stranger, s.prescription(), c.facility()).andExpect(status().isNotFound());
		share(stranger, UUID.randomUUID().toString(), c.facility()).andExpect(status().isNotFound());
		String share = shared(s, c);
		revoke(stranger, share).andExpect(status().isNotFound());
		myShares(stranger).andExpect(status().isOk()).andExpect(
				org.springframework.test.web.servlet.result.MockMvcResultMatchers.jsonPath("$.items.length()").value(0));
		// The doctor who wrote it is not a patient here and cannot send it anywhere.
		share(s.doctor(), s.prescription(), c.facility()).andExpect(status().isForbidden());
		openShare(c.pharmacist(), share).andExpect(status().isOk());
	}

	@Test
	void aGuardianSharesForADependant_onlyWhileTheAuthorityIsInForce() throws Exception {
		String guardian = patient();
		String child = dependantOf(guardian);
		Script s = script(guardian, child);
		Counter c = counter();
		String share = shared(s, c);
		openShare(c.pharmacist(), share).andExpect(status().isOk());
		revoke(guardian, share).andExpect(status().isOk());

		// The authority has ended: the former guardian can no longer send the prescription anywhere.
		jdbc.update("update patients.dependants set valid_until = current_date - 1 where id = ?::uuid", child);
		share(guardian, s.prescription(), c.facility()).andExpect(status().isNotFound());
		myShares(guardian).andExpect(org.springframework.test.web.servlet.result.MockMvcResultMatchers.jsonPath("$.items.length()").value(0));
	}

	@Test
	void aPharmacistIsToldOnlyTheirOwnPharmacies() throws Exception {
		Counter mine = counter();
		Counter other = counter();

		mvc.perform(as(get("/api/v1/pharmacies/mine"), mine.pharmacist())).andExpect(status().isOk())
				.andExpect(jsonPath("$.items.length()").value(1))
				.andExpect(jsonPath("$.items[0].facilityId").value(mine.facility()));
		mvc.perform(as(get("/api/v1/pharmacies/mine"), other.pharmacist())).andExpect(status().isOk())
				.andExpect(jsonPath("$.items[0].facilityId").value(other.facility()));

		mvc.perform(get("/api/v1/pharmacies/mine")).andExpect(status().isUnauthorized());
		mvc.perform(as(get("/api/v1/pharmacies/mine"), patient())).andExpect(status().isForbidden());
		mvc.perform(as(get("/api/v1/pharmacies/mine"), mine.owner())).andExpect(status().isForbidden());

		String waiting = newSubject();
		verify(submittedProfessional(waiting, "PHARMACIST"));
		mvc.perform(as(get("/api/v1/pharmacies/mine"), waiting)).andExpect(status().isOk())
				.andExpect(jsonPath("$.items.length()").value(0));
	}

	@Test
	void aPharmacistOfAnotherPharmacySeesNothing() throws Exception {
		Script s = script();
		Counter c = counter();
		Counter other = counter();
		String share = shared(s, c);
		queue(other.pharmacist(), c.facility()).andExpect(status().isNotFound());
		openShare(other.pharmacist(), share).andExpect(status().isNotFound());
		dispense(other.pharmacist(), share, give(1)).andExpect(status().isNotFound());
		reject(other.pharmacist(), share, "OTHER").andExpect(status().isNotFound());
		openShare(other.pharmacist(), UUID.randomUUID().toString()).andExpect(status().isNotFound());
		assertThat(dispensings(s.prescription())).isZero();
	}

	@Test
	void onlyAVerifiedPharmacistMayUseTheCounter() throws Exception {
		Script s = script();
		Counter c = counter();
		String share = shared(s, c);
		String staff = memberOf(c.facility(), "STAFF");
		String unverified = newSubject();
		submittedProfessional(unverified, "PHARMACIST");
		// The owner and staff of the pharmacy, the prescriber, the patient, an unverified pharmacist and platform staff.
		for (String who : new String[] { c.owner(), staff, s.doctor(), s.patient(), unverified, officer(), newSubject() }) {
			queue(who, c.facility()).andExpect(status().isForbidden());
			openShare(who, share).andExpect(status().isForbidden());
			dispense(who, share, give(1)).andExpect(status().isForbidden());
			reject(who, share, "OTHER").andExpect(status().isForbidden());
		}
		assertThat(dispensings(s.prescription())).isZero();
	}

	@Test
	void aPharmacistWhoseVerificationOrPharmacyIsWithdrawnLosesAccessAtOnce() throws Exception {
		Script s = script();
		Counter c = counter();
		String share = shared(s, c);
		openShare(c.pharmacist(), share).andExpect(status().isOk());
		jdbc.update("update professionals.professional_profiles set profile_status = 'SUSPENDED' where id = ?::uuid", c.professional());
		openShare(c.pharmacist(), share).andExpect(status().isForbidden());
		dispense(c.pharmacist(), share, give(1)).andExpect(status().isForbidden());

		Counter second = counter();
		revoke(s.patient(), share).andExpect(status().isOk());
		String again = shared(s, second);
		jdbc.update("update facilities.healthcare_facilities set status = 'SUSPENDED' where id = ?::uuid", second.facility());
		openShare(second.pharmacist(), again).andExpect(status().isNotFound());
		dispense(second.pharmacist(), again, give(1)).andExpect(status().isNotFound());
		share(s.patient(), s.prescription(), second.facility()).andExpect(status().isUnprocessableContent());
		assertThat(dispensings(s.prescription())).isZero();
	}

	@Test
	void aPrescriptionCanOnlyGoToAVerifiedPharmacy() throws Exception {
		Script s = script();
		String clinic = verifiedFacility(newSubject(), CONSULTATION);
		share(s.patient(), s.prescription(), clinic).andExpect(status().isUnprocessableContent());
		share(s.patient(), s.prescription(), UUID.randomUUID().toString()).andExpect(status().isUnprocessableContent());
	}

	@Test
	void aPharmacistCannotDispenseTheirOwnPrescription() throws Exception {
		Counter c = counter();
		// The same person is a patient and works the counter.
		mvc.perform(json(as(post("/api/v1/patients/me"), c.pharmacist()), """
				{"legalName":"Juma Test","dateOfBirth":"1988-02-02","phone":"+255%d","preferredLanguage":"sw",
				 "privacyNoticeVersion":"test-1"}""".formatted(700000000L + (long) (Math.random() * 99999999))))
				.andExpect(status().isCreated());
		Script s = script(c.pharmacist());
		String share = shared(s, c);
		dispense(c.pharmacist(), share, give(1)).andExpect(status().isUnprocessableContent());
		assertThat(dispensings(s.prescription())).isZero();
	}
}
