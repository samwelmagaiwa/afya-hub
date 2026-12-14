package tz.healthcare.modules.clinical;

import static org.assertj.core.api.Assertions.assertThat;
import static org.assertj.core.api.Assertions.assertThatThrownBy;
import static org.springframework.test.web.servlet.result.MockMvcResultMatchers.jsonPath;
import static org.springframework.test.web.servlet.result.MockMvcResultMatchers.status;

import java.time.Instant;
import java.time.temporal.ChronoUnit;
import java.util.ArrayList;
import java.util.List;
import java.util.UUID;
import java.util.concurrent.CountDownLatch;
import java.util.concurrent.ExecutorService;
import java.util.concurrent.Executors;
import java.util.concurrent.Future;

import org.junit.jupiter.api.Test;
import org.springframework.test.context.TestPropertySource;

/** Issuing, signing, cancelling, replacing and expiry (threat model X4 to X10). */
// The limiter is off so many requests from one test user reach the rules under test; PrescriptionLimitsIT proves the limits.
@TestPropertySource(properties = "afya.rate-limit.enabled=false")
class PrescriptionIT extends PrescriptionTestBase {

	@Test
	void theConsultationMustFit() throws Exception {
		Consult v = consult();
		issue(v.doctor(), UUID.randomUUID().toString(), standard()).andExpect(status().isNotFound());
		// A nursing encounter is not a consultation.
		jdbc.update("update encounters.encounters set family = 'NURSING' where id = ?::uuid", v.encounter());
		issue(v.doctor(), v.encounter(), standard()).andExpect(status().isUnprocessableContent());
		jdbc.update("update encounters.encounters set family = 'CONSULTATION' where id = ?::uuid", v.encounter());
		// A completed consultation takes no new prescription.
		write(v.doctor(), v.encounter(), "NOTE", "Seen.", key()).andExpect(status().isCreated());
		issue(v.doctor(), v.encounter(), standard()).andExpect(status().isCreated());
		complete(v.doctor(), v.encounter()).andExpect(status().isOk());
		issue(v.doctor(), v.encounter(), standard()).andExpect(status().isUnprocessableContent());
		assertThat(count(v.encounter())).isEqualTo(1L);
	}

	@Test
	void hostileAndMalformedItemsAreRefused() throws Exception {
		Consult v = consult();
		String d = v.doctor();
		String ok = standard();
		issue(d, v.encounter(), ok.replace("\"confirmsNoControlledMedicine\":true", "\"confirmsNoControlledMedicine\":false"))
				.andExpect(status().isUnprocessableContent());
		issue(d, v.encounter(), ok.replace(",\"confirmsNoControlledMedicine\":true", "")).andExpect(status().isBadRequest()); // the field is required
		issue(d, v.encounter(), "{\"items\":[],\"confirmsNoControlledMedicine\":true}").andExpect(status().isBadRequest());
		List<String> eleven = new ArrayList<>();
		for (int i = 0; i < 11; i++) {
			eleven.add(item("Medicine" + (char) ('A' + i)));
		}
		issue(d, v.encounter(), body(eleven.toArray(new String[0]))).andExpect(status().isBadRequest());
		issue(d, v.encounter(), ok.replace("\"ORAL\"", "\"ORALLY\"")).andExpect(status().isUnprocessableContent());
		issue(d, v.encounter(), ok.replace("\"ORAL\"", "\"oral\"")).andExpect(status().isBadRequest());
		issue(d, v.encounter(), body(item("<script>alert(1)</script>"))).andExpect(status().isUnprocessableContent());
		issue(d, v.encounter(), ok.replace("Take after food.", "Take\\u0007food")).andExpect(status().isUnprocessableContent());
		issue(d, v.encounter(), body(item("Amoxicillin"), item(" amoxi cillin "))).andExpect(status().isUnprocessableContent());
		issue(d, v.encounter(), ok.replace("\"durationDays\":7", "\"durationDays\":0")).andExpect(status().isBadRequest());
		issue(d, v.encounter(), ok.replace("\"durationDays\":7", "\"durationDays\":91")).andExpect(status().isBadRequest());
		issue(d, v.encounter(), ok.replace("\"quantity\":21", "\"quantity\":1001")).andExpect(status().isBadRequest());
		issue(d, v.encounter(), ok.replace("\"validForDays\":14", "\"validForDays\":91")).andExpect(status().isBadRequest());
		issue(d, v.encounter(), ok.replace("\"validForDays\":14", "\"validForDays\":0")).andExpect(status().isBadRequest());
		issue(d, v.encounter(), body(item("x".repeat(121)))).andExpect(status().isBadRequest());
		// Nobody sends an id, a time or a price: unknown fields are refused, in the body and in an item.
		issue(d, v.encounter(), ok.replace("{\"items\"", "{\"patientId\":\"" + UUID.randomUUID() + "\",\"items\"")).andExpect(status().isBadRequest());
		issue(d, v.encounter(), ok.replace("{\"items\"", "{\"professionalId\":\"" + UUID.randomUUID() + "\",\"items\"")).andExpect(status().isBadRequest());
		issue(d, v.encounter(), ok.replace("\"route\"", "\"price\":5,\"route\"")).andExpect(status().isBadRequest());
		mvc.perform(json(as(org.springframework.test.web.servlet.request.MockMvcRequestBuilders.post("/api/v1/encounters/not-a-uuid/prescriptions"), d), ok)
				.header("Idempotency-Key", key())).andExpect(status().isBadRequest());
		assertThat(count(v.encounter())).isZero();
		// Quotes and SQL are plain text: bound, encrypted, returned as written, and the table stays.
		String sql = "Amox'; DROP TABLE clinical.prescriptions; --";
		String id = read(issue(d, v.encounter(), body(item(sql))).andExpect(status().isCreated()), "$.id");
		prescription(d, id).andExpect(jsonPath("$.items[0].medicine").value(sql));
		assertThat(count(v.encounter())).isEqualTo(1L);
	}

	@Test
	void aPrescriptionIsSignedAndEncrypted() throws Exception {
		Consult v = consult();
		String body = body(item(MEDICINE));
		String json = body(issue(v.doctor(), v.encounter(), body).andExpect(status().isCreated())
				.andExpect(jsonPath("$.status").value("ACTIVE")).andExpect(jsonPath("$.prescriberName").value("Neema Kimaro"))
				.andExpect(jsonPath("$.items[0].medicine").value(MEDICINE)));
		assertThat(json).doesNotContain("professionalId", "patientId", "facilityId", "items_enc");
		String id = read(prescriptions(v.doctor(), v.encounter()), "$.items[0].id");
		String stored = jdbc.queryForObject("select items_enc from clinical.prescriptions where id = ?::uuid", String.class, id);
		assertThat(stored).doesNotContain(MEDICINE);
		assertThatThrownBy(() -> jdbc.update("update clinical.prescriptions set item_count = 2 where id = ?::uuid", id))
				.rootCause().hasMessageContaining("append-only");
		assertThatThrownBy(() -> jdbc.update("delete from clinical.prescriptions where id = ?::uuid", id))
				.rootCause().hasMessageContaining("append-only");
		cancel(v.doctor(), id, "ENTERED_IN_ERROR").andExpect(status().isOk());
		assertThatThrownBy(() -> jdbc.update("update clinical.prescription_cancellations set reason = 'REPLACED' where prescription_id = ?::uuid", id))
				.rootCause().hasMessageContaining("append-only");
		assertThatThrownBy(() -> jdbc.update("delete from clinical.prescription_cancellations where prescription_id = ?::uuid", id))
				.rootCause().hasMessageContaining("append-only");
		// The database also refuses a validity longer than 90 days, whatever wrote the row.
		assertThatThrownBy(() -> jdbc.update("insert into clinical.prescriptions (id, encounter_id, patient_id, subject_id, subject_public_id, "
				+ "professional_id, prescriber_name, profession_code, facility_id, item_count, items_enc, issued_at, expires_at) "
				+ "select gen_random_uuid(), encounter_id, patient_id, subject_id, subject_public_id, professional_id, prescriber_name, "
				+ "profession_code, facility_id, 1, items_enc, issued_at, issued_at + interval '91 days' from clinical.prescriptions where id = ?::uuid", id))
				.rootCause().hasMessageContaining("prescriptions_validity_ck");
		// A ciphertext copied into another row cannot be read there: the read fails closed.
		Consult other = consult();
		issued(other);
		jdbc.update("insert into clinical.prescriptions (id, encounter_id, patient_id, subject_id, subject_public_id, professional_id, "
				+ "prescriber_name, profession_code, facility_id, item_count, items_enc, issued_at, expires_at) "
				+ "select gen_random_uuid(), ?::uuid, patient_id, subject_id, subject_public_id, professional_id, prescriber_name, "
				+ "profession_code, facility_id, item_count, items_enc, issued_at, expires_at from clinical.prescriptions where id = ?::uuid",
				other.encounter(), id);
		assertThat(prescriptions(other.doctor(), other.encounter()).andReturn().getResponse().getStatus()).isGreaterThanOrEqualTo(400);
	}

	@Test
	void aRetryDoesNotIssueTwice() throws Exception {
		Consult v = consult();
		String key = key();
		String id = read(issue(v.doctor(), v.encounter(), standard(), key).andExpect(status().isCreated()), "$.id");
		issue(v.doctor(), v.encounter(), standard(), key).andExpect(status().isCreated()).andExpect(jsonPath("$.id").value(id));
		issue(v.doctor(), v.encounter(), body(item("Paracetamol")), key).andExpect(status().isUnprocessableContent());
		mvc.perform(json(as(org.springframework.test.web.servlet.request.MockMvcRequestBuilders.post("/api/v1/encounters/" + v.encounter() + "/prescriptions"),
				v.doctor()), standard())).andExpect(status().isUnprocessableContent());
		assertThat(count(v.encounter())).isEqualTo(1L);
	}

	@Test
	void cancellationRules() throws Exception {
		Consult v = consult();
		String id = issued(v);
		cancel(v.patient(), id, "PATIENT_REQUEST").andExpect(status().isForbidden()); // the patient cannot cancel
		cancel(v.doctor(), id, "REPLACED").andExpect(status().isUnprocessableContent()); // set by the server only
		cancel(v.doctor(), id, "BOGUS").andExpect(status().isUnprocessableContent());
		mvc.perform(json(as(org.springframework.test.web.servlet.request.MockMvcRequestBuilders.post("/api/v1/prescriptions/" + id + "/cancellation"), v.doctor()),
				"{\"reason\":\"ENTERED_IN_ERROR\",\"note\":\"x\"}")).andExpect(status().isBadRequest());
		cancel(v.doctor(), UUID.randomUUID().toString(), "ENTERED_IN_ERROR").andExpect(status().isNotFound());
		cancel(v.doctor(), id, "ENTERED_IN_ERROR").andExpect(status().isOk()).andExpect(jsonPath("$.status").value("CANCELLED"))
				.andExpect(jsonPath("$.cancellationReason").value("ENTERED_IN_ERROR"));
		cancel(v.doctor(), id, "CLINICAL_CHANGE").andExpect(status().isUnprocessableContent());
		prescription(v.patient(), id).andExpect(jsonPath("$.status").value("CANCELLED"));
		assertThat(auditRows("PRESCRIPTION_CANCELLED", id)).isEqualTo(1L);
		// An expired prescription cannot be cancelled either.
		String old = planted(v, 10, 5);
		cancel(v.doctor(), old, "ENTERED_IN_ERROR").andExpect(status().isUnprocessableContent());
	}

	@Test
	void racingCancellationsGiveOne() throws Exception {
		Consult v = consult();
		String id = issued(v);
		ExecutorService pool = Executors.newFixedThreadPool(4);
		CountDownLatch go = new CountDownLatch(1);
		List<Future<Integer>> results = new ArrayList<>();
		for (int i = 0; i < 4; i++) {
			results.add(pool.submit(() -> {
				go.await();
				return cancel(v.doctor(), id, "ENTERED_IN_ERROR").andReturn().getResponse().getStatus();
			}));
		}
		go.countDown();
		int ok = 0;
		for (Future<Integer> f : results) {
			if (f.get() == 200) {
				ok++;
			}
		}
		pool.shutdown();
		assertThat(ok).isEqualTo(1);
		assertThat(jdbc.queryForObject("select count(*) from clinical.prescription_cancellations where prescription_id = ?::uuid", Long.class, id))
				.isEqualTo(1L);
	}

	@Test
	void aReplacementCancelsTheOldOne() throws Exception {
		Consult v = consult();
		String first = issued(v);
		String replaced = body(item("Paracetamol")).replace("{\"items\"", "{\"replacesPrescriptionId\":\"" + first + "\",\"items\"");
		// A refused replacement leaves the old prescription active (nothing half-done).
		issue(v.doctor(), v.encounter(), replaced.replace("\"ORAL\"", "\"ORALLY\"")).andExpect(status().isUnprocessableContent());
		prescription(v.doctor(), first).andExpect(jsonPath("$.status").value("ACTIVE"));
		String second = read(issue(v.doctor(), v.encounter(), replaced).andExpect(status().isCreated())
				.andExpect(jsonPath("$.replacesPrescriptionId").value(first)), "$.id");
		prescription(v.doctor(), first).andExpect(jsonPath("$.status").value("CANCELLED")).andExpect(jsonPath("$.cancellationReason").value("REPLACED"));
		prescription(v.doctor(), second).andExpect(jsonPath("$.status").value("ACTIVE"));
		// It cannot be replaced twice, and a prescription of another consultation or an unknown one cannot be replaced.
		issue(v.doctor(), v.encounter(), replaced).andExpect(status().isUnprocessableContent());
		Consult other = consult();
		issue(other.doctor(), other.encounter(), body(item("Paracetamol")).replace("{\"items\"", "{\"replacesPrescriptionId\":\"" + second + "\",\"items\""))
				.andExpect(status().isUnprocessableContent());
		issue(v.doctor(), v.encounter(), body(item("Paracetamol")).replace("{\"items\"", "{\"replacesPrescriptionId\":\"" + UUID.randomUUID() + "\",\"items\""))
				.andExpect(status().isUnprocessableContent());
		assertThat(count(v.encounter())).isEqualTo(2L);
		// Two replacements of the same prescription at once: one wins.
		String third = body(item("Ibuprofen")).replace("{\"items\"", "{\"replacesPrescriptionId\":\"" + second + "\",\"items\"");
		ExecutorService pool = Executors.newFixedThreadPool(3);
		CountDownLatch go = new CountDownLatch(1);
		List<Future<Integer>> results = new ArrayList<>();
		for (int i = 0; i < 3; i++) {
			results.add(pool.submit(() -> {
				go.await();
				return issue(v.doctor(), v.encounter(), third).andReturn().getResponse().getStatus();
			}));
		}
		go.countDown();
		int created = 0;
		for (Future<Integer> f : results) {
			if (f.get() == 201) {
				created++;
			}
		}
		pool.shutdown();
		assertThat(created).isEqualTo(1);
		assertThat(jdbc.queryForObject("select count(*) from clinical.prescriptions where replaces_id = ?::uuid", Long.class, second)).isEqualTo(1L);
	}

	@Test
	void anExpiredPrescriptionIsShownAsExpired() throws Exception {
		Consult v = consult();
		String id = issued(v);
		prescription(v.doctor(), id).andExpect(jsonPath("$.status").value("ACTIVE"));
		Instant issuedAt = Instant.parse(read(prescription(v.doctor(), id), "$.issuedAt"));
		Instant expiresAt = Instant.parse(read(prescription(v.doctor(), id), "$.expiresAt"));
		assertThat(ChronoUnit.DAYS.between(issuedAt, expiresAt)).isEqualTo(14L);
		String old = planted(v, 10, 5);
		prescription(v.doctor(), old).andExpect(jsonPath("$.status").value("EXPIRED"));
		prescription(v.patient(), old).andExpect(jsonPath("$.status").value("EXPIRED"));
		mvc.perform(as(org.springframework.test.web.servlet.request.MockMvcRequestBuilders.get("/api/v1/patients/me/prescriptions?status=EXPIRED"), v.patient()))
				.andExpect(jsonPath("$.length()").value(1)).andExpect(jsonPath("$[0].id").value(old));
		mvc.perform(as(org.springframework.test.web.servlet.request.MockMvcRequestBuilders.get("/api/v1/patients/me/prescriptions?status=ACTIVE"), v.patient()))
				.andExpect(jsonPath("$.length()").value(1)).andExpect(jsonPath("$[0].id").value(id));
		// The default validity is 30 days.
		String thirty = read(issue(v.doctor(), v.encounter(), standard().replace(",\"validForDays\":14", "")).andExpect(status().isCreated()), "$.id");
		assertThat(ChronoUnit.DAYS.between(Instant.parse(read(prescription(v.doctor(), thirty), "$.issuedAt")),
				Instant.parse(read(prescription(v.doctor(), thirty), "$.expiresAt")))).isEqualTo(30L);
	}
}
