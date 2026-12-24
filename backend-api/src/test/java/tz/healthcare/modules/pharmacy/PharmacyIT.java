package tz.healthcare.modules.pharmacy;

import static org.assertj.core.api.Assertions.assertThat;
import static org.springframework.test.web.servlet.request.MockMvcRequestBuilders.post;
import static org.springframework.test.web.servlet.result.MockMvcResultMatchers.content;
import static org.springframework.test.web.servlet.result.MockMvcResultMatchers.jsonPath;
import static org.springframework.test.web.servlet.result.MockMvcResultMatchers.status;

import java.time.LocalDate;
import java.util.List;
import java.util.concurrent.CompletableFuture;

import org.hamcrest.Matchers;
import org.junit.jupiter.api.Test;

/** Sharing and dispensing: the normal path, and the rules on quantity, repetition, time and input. */
class PharmacyIT extends PharmacyTestBase {

	@Test
	void shareThenDispenseInTwoVisits_neverShowsThePatientsName() throws Exception {
		Script s = script();
		Counter c = counter();
		String share = shared(s, c);

		queue(c.pharmacist(), c.facility()).andExpect(status().isOk()).andExpect(jsonPath("$.items.length()").value(1))
				.andExpect(jsonPath("$.items[0].shareId").value(share)).andExpect(jsonPath("$.items[0].status").value("WAITING"))
				.andExpect(content().string(Matchers.not(Matchers.containsString(MEDICINE))))
				.andExpect(content().string(Matchers.not(Matchers.containsString("Mwakyusa"))));
		openShare(c.pharmacist(), share).andExpect(status().isOk()).andExpect(jsonPath("$.items[0].medicine").value(MEDICINE))
				.andExpect(jsonPath("$.items[0].remainingQuantity").value(PRESCRIBED))
				.andExpect(content().string(Matchers.not(Matchers.containsString("Mwakyusa"))))
				.andExpect(content().string(Matchers.not(Matchers.containsString(s.encounter()))));

		dispense(c.pharmacist(), share, give(10)).andExpect(status().isCreated())
				.andExpect(jsonPath("$.status").value("PARTLY_DISPENSED"))
				.andExpect(jsonPath("$.items[0].remainingQuantity").value(PRESCRIBED - 10));
		dispense(c.pharmacist(), share, give(PRESCRIBED - 10)).andExpect(status().isCreated())
				.andExpect(jsonPath("$.status").value("DISPENSED"))
				.andExpect(jsonPath("$.items[0].remainingQuantity").value(0));

		myShares(s.patient()).andExpect(status().isOk()).andExpect(jsonPath("$.items[0].status").value("DISPENSED"))
				.andExpect(jsonPath("$.items[0].dispensings.length()").value(2))
				.andExpect(jsonPath("$.items[0].dispensings[0].lines[0].batchNumber").value("BN-2041/A"));
		queue(c.pharmacist(), c.facility()).andExpect(jsonPath("$.items.length()").value(0));
		dispense(c.pharmacist(), share, give(1)).andExpect(status().isUnprocessableContent());
		share(s.patient(), s.prescription(), c.facility()).andExpect(status().isUnprocessableContent());
	}

	@Test
	void theLimitHoldsAcrossPharmacies() throws Exception {
		Script s = script();
		Counter first = counter();
		Counter second = counter();
		String one = shared(s, first);
		share(s.patient(), s.prescription(), second.facility()).andExpect(status().isConflict());
		dispense(first.pharmacist(), one, give(15)).andExpect(status().isCreated());
		revoke(s.patient(), one).andExpect(status().isOk()).andExpect(jsonPath("$.status").value("REVOKED"));
		dispense(first.pharmacist(), one, give(1)).andExpect(status().isUnprocessableContent());

		String two = shared(s, second);
		openShare(second.pharmacist(), two).andExpect(jsonPath("$.items[0].remainingQuantity").value(PRESCRIBED - 15))
				// What another pharmacy did is a total only: not who, when or which batch.
				.andExpect(jsonPath("$.dispensings.length()").value(0));
		dispense(second.pharmacist(), two, give(7)).andExpect(status().isUnprocessableContent());
		dispense(second.pharmacist(), two, give(6)).andExpect(status().isCreated()).andExpect(jsonPath("$.status").value("DISPENSED"));
		assertThat(dispensings(s.prescription())).isEqualTo(2);
	}

	@Test
	void aRepeatedRequestDispensesOnce() throws Exception {
		Script s = script();
		Counter c = counter();
		String share = shared(s, c);
		String key = key();
		dispense(c.pharmacist(), share, give(5), key).andExpect(status().isCreated());
		dispense(c.pharmacist(), share, give(5), key).andExpect(status().isCreated())
				.andExpect(jsonPath("$.items[0].remainingQuantity").value(PRESCRIBED - 5));
		assertThat(dispensings(s.prescription())).isEqualTo(1);
		dispense(c.pharmacist(), share, give(6), key).andExpect(status().isUnprocessableContent());
		mvc.perform(json(as(post("/api/v1/pharmacy-shares/" + share + "/dispensings"), c.pharmacist()), give(1)))
				.andExpect(status().isUnprocessableContent());
		assertThat(dispensings(s.prescription())).isEqualTo(1);
	}

	@Test
	void twoDispensingsAtOnce_cannotExceedThePrescription() throws Exception {
		Script s = script();
		Counter c = counter();
		String share = shared(s, c);
		List<CompletableFuture<Integer>> attempts = java.util.stream.IntStream.range(0, 2)
				.mapToObj(i -> CompletableFuture.supplyAsync(() -> {
					try {
						return dispense(c.pharmacist(), share, give(PRESCRIBED)).andReturn().getResponse().getStatus();
					}
					catch (Exception ex) {
						throw new IllegalStateException(ex);
					}
				})).toList();
		assertThat(attempts.stream().map(CompletableFuture::join)).containsExactlyInAnyOrder(201, 422);
		assertThat(dispensings(s.prescription())).isEqualTo(1);
	}

	@Test
	void aCancelledPrescription_cannotBeSharedOrDispensed() throws Exception {
		Script s = script();
		Counter c = counter();
		String share = shared(s, c);
		mvc.perform(json(as(post("/api/v1/prescriptions/" + s.prescription() + "/cancellation"), s.doctor()),
				"{\"reason\":\"CLINICAL_CHANGE\"}")).andExpect(status().isOk());

		dispense(c.pharmacist(), share, give(1)).andExpect(status().isUnprocessableContent());
		openShare(c.pharmacist(), share).andExpect(status().isNotFound());
		queue(c.pharmacist(), c.facility()).andExpect(jsonPath("$.items.length()").value(0));
		myShares(s.patient()).andExpect(jsonPath("$.items[0].status").value("PRESCRIPTION_ENDED"));
		share(s.patient(), s.prescription(), c.facility()).andExpect(status().isUnprocessableContent());
		assertThat(dispensings(s.prescription())).isZero();
	}

	@Test
	void aRejectionTellsThePatientWhy_andTheyMayGoElsewhere() throws Exception {
		Script s = script();
		Counter c = counter();
		String share = shared(s, c);
		reject(c.pharmacist(), share, "BECAUSE").andExpect(status().isUnprocessableContent());
		reject(c.pharmacist(), share, "OUT_OF_STOCK").andExpect(status().isOk()).andExpect(jsonPath("$.status").value("REJECTED"))
				.andExpect(jsonPath("$.items.length()").value(0));
		openShare(c.pharmacist(), share).andExpect(status().isNotFound());
		dispense(c.pharmacist(), share, give(1)).andExpect(status().isUnprocessableContent());
		myShares(s.patient()).andExpect(jsonPath("$.items[0].rejectionReason").value("OUT_OF_STOCK"));
		share(s.patient(), s.prescription(), counter().facility()).andExpect(status().isCreated());
	}

	@Test
	void anExpiredShare_isClosedToTheCounter() throws Exception {
		Script s = script();
		Counter c = counter();
		// Rows cannot be changed, so an old share is inserted as it would have been written eight days ago.
		String old = java.util.UUID.randomUUID().toString();
		String current = shared(s, c);
		jdbc.update("insert into pharmacy.prescription_shares (id, prescription_id, patient_id, subject_id, subject_public_id, "
				+ "facility_id, shared_by_user, shared_at, expires_at) select ?::uuid, prescription_id, patient_id, subject_id, "
				+ "subject_public_id, facility_id, shared_by_user, now() - interval '8 days', now() - interval '1 day' "
				+ "from pharmacy.prescription_shares where id = ?::uuid", old, current);
		openShare(c.pharmacist(), old).andExpect(status().isNotFound());
		dispense(c.pharmacist(), old, give(1)).andExpect(status().isUnprocessableContent());
		assertThat(dispensings(s.prescription())).isZero();
	}

	@Test
	void badInputIsRefused_andNothingIsWritten() throws Exception {
		Script s = script();
		Counter c = counter();
		String share = shared(s, c);
		LocalDate good = LocalDate.now().plusMonths(3);
		for (String body : List.of(
				dispensing(line(1, 1, "B1", LocalDate.now().minusDays(1))),
				dispensing(line(1, 1, "'; DROP TABLE pharmacy.dispensings; --", good)),
				dispensing(line(1, 1, "<script>", good)),
				dispensing(line(2, 1, "B1", good)),
				dispensing(line(1, 1, "B1", good), line(1, 1, "B2", good)),
				dispensing(line(1, PRESCRIBED + 1, "B1", good)),
				give(1).replace("\"confirmsPrescriptionReviewed\":true", "\"confirmsPrescriptionReviewed\":false"))) {
			dispense(c.pharmacist(), share, body).andExpect(status().isUnprocessableContent());
		}
		for (String body : List.of(
				dispensing(line(1, 0, "B1", good)),
				dispensing(line(1, -5, "B1", good)),
				dispensing(),
				give(1).replace("\"counselled\":true", "\"counselled\":true,\"professionalId\":\"x\""),
				give(1).replace("\"line\":1,", "\"line\":1,\"medicine\":\"Other\","),
				"{not json")) {
			dispense(c.pharmacist(), share, body).andExpect(status().isBadRequest());
		}
		assertThat(dispensings(s.prescription())).isZero();
		openShare(c.pharmacist(), "1' OR '1'='1").andExpect(status().isBadRequest());
		mvc.perform(as(org.springframework.test.web.servlet.request.MockMvcRequestBuilders
				.get("/api/v1/patients/me/pharmacy-shares?size=1000"), s.patient())).andExpect(status().is4xxClientError());
	}

	@Test
	void whatWasDispensedIsStoredEncrypted() throws Exception {
		Script s = script();
		Counter c = counter();
		String share = shared(s, c);
		dispense(c.pharmacist(), share, give(3)).andExpect(status().isCreated());
		String stored = jdbc.queryForObject("select lines_enc from pharmacy.dispensings where share_id = ?::uuid", String.class, share);
		assertThat(stored).doesNotContain("BN-2041").doesNotContain("quantity").doesNotContain(MEDICINE);
	}
}
