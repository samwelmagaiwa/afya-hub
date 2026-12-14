package tz.healthcare.modules.encounter;

import static org.assertj.core.api.Assertions.assertThat;
import static org.assertj.core.api.Assertions.assertThatThrownBy;
import static org.springframework.test.web.servlet.request.MockMvcRequestBuilders.post;
import static org.springframework.test.web.servlet.result.MockMvcResultMatchers.jsonPath;
import static org.springframework.test.web.servlet.result.MockMvcResultMatchers.status;

import java.util.UUID;

import org.junit.jupiter.api.Test;
import org.springframework.test.context.TestPropertySource;

/** Writing, signing, amending and completing (threat model E9 to E13, E15). */
// The limiter is off so many requests from one test user reach the rules under test; EncounterLimitsIT proves the limits.
@TestPropertySource(properties = "afya.rate-limit.enabled=false")
class ClinicalRecordIT extends EncounterTestBase {

	private static final String NOTE = "Fever for two days. BP <90 systolic on arrival.\nPlan: fluids, review in 24 hours.";

	@Test
	void aRecordIsSignedAndReadBack_withLineBreaksAndSigns() throws Exception {
		Visit v = visit();
		write(v.clinic().nurse(), v.encounter(), "NOTE", NOTE, key()).andExpect(status().isCreated())
				.andExpect(jsonPath("$.type").value("NOTE")).andExpect(jsonPath("$.body").value(NOTE))
				.andExpect(jsonPath("$.authorName").value("Neema Kimaro")).andExpect(jsonPath("$.signedAt").isNotEmpty());
		write(v.clinic().nurse(), v.encounter(), "ADVICE", "Drink plenty of fluids.", key()).andExpect(status().isCreated());
		records(v.clinic().nurse(), v.encounter()).andExpect(status().isOk()).andExpect(jsonPath("$.items.length()").value(2))
				.andExpect(jsonPath("$.items[0].body").value(NOTE)).andExpect(jsonPath("$.items[1].type").value("ADVICE"));
		assertThat(auditRows("CLINICAL_RECORD_ADDED", v.encounter())).isEqualTo(2);
	}

	@Test
	void theBodyIsEncryptedAtRest_andNeverInTheAudit() throws Exception {
		Visit v = visit();
		String id = read(write(v.clinic().nurse(), v.encounter(), "NOTE", "Suspected malaria, started treatment", key())
				.andExpect(status().isCreated()), "$.id");
		String stored = jdbc.queryForObject("select body_enc from encounters.clinical_records where id = ?::uuid", String.class, id);
		assertThat(stored).isNotBlank().doesNotContain("malaria").doesNotContain("treatment");
		assertThat(jdbc.queryForObject("select count(*) from audit.audit_events where details like '%malaria%'", Long.class)).isZero();
	}

	@Test
	void aCiphertextCopiedToAnotherRecordIsNotReadable() throws Exception {
		Visit v = visit();
		String a = read(write(v.clinic().nurse(), v.encounter(), "NOTE", "The first secret note", key()).andExpect(status().isCreated()), "$.id");
		String copied = UUID.randomUUID().toString();
		jdbc.update("insert into encounters.clinical_records (id, encounter_id, record_type, body_enc, author_professional_id, "
				+ "author_name, created_at, signed_at) select ?::uuid, encounter_id, record_type, body_enc, author_professional_id, "
				+ "author_name, created_at, signed_at from encounters.clinical_records where id = ?::uuid", copied, a);
		int s = records(v.clinic().nurse(), v.encounter()).andReturn().getResponse().getStatus();
		assertThat(s).isGreaterThanOrEqualTo(400); // fails closed rather than showing the copy
	}

	@Test
	void aSignedRecordCannotBeChanged_evenByTheDatabaseOwner() throws Exception {
		Visit v = visit();
		String id = read(write(v.clinic().nurse(), v.encounter(), "NOTE", "Original text", key()).andExpect(status().isCreated()), "$.id");
		assertThatThrownBy(() -> jdbc.update("update encounters.clinical_records set body_enc = 'x' where id = ?::uuid", id))
				.rootCause().hasMessageContaining("append-only");
		assertThatThrownBy(() -> jdbc.update("delete from encounters.clinical_records where id = ?::uuid", id))
				.rootCause().hasMessageContaining("append-only");
		records(v.clinic().nurse(), v.encounter()).andExpect(jsonPath("$.items[0].body").value("Original text"));
	}

	@Test
	void aCorrectionAmendsAndKeepsTheOriginal() throws Exception {
		Visit v = visit();
		String original = read(write(v.clinic().nurse(), v.encounter(), "ASSESSMENT", "Mild dehydration", key())
				.andExpect(status().isCreated()), "$.id");
		amend(v.clinic().nurse(), v.encounter(), "ASSESSMENT", "Correction: moderate dehydration", original)
				.andExpect(status().isCreated()).andExpect(jsonPath("$.amendsRecordId").value(original));
		records(v.clinic().nurse(), v.encounter()).andExpect(jsonPath("$.items.length()").value(2))
				.andExpect(jsonPath("$.items[0].body").value("Mild dehydration"))
				.andExpect(jsonPath("$.items[1].amendsRecordId").value(original));
		// a record of another encounter, or one that does not exist, cannot be amended
		Visit other = visit();
		String foreign = read(write(other.clinic().nurse(), other.encounter(), "NOTE", "Someone else's note", key())
				.andExpect(status().isCreated()), "$.id");
		amend(v.clinic().nurse(), v.encounter(), "NOTE", "Cross-encounter", foreign).andExpect(status().isUnprocessableContent());
		amend(v.clinic().nurse(), v.encounter(), "NOTE", "Missing", UUID.randomUUID().toString()).andExpect(status().isUnprocessableContent());
		// and the database refuses it too, whatever the service does
		assertThatThrownBy(() -> jdbc.update("insert into encounters.clinical_records (id, encounter_id, record_type, body_enc, "
				+ "author_professional_id, author_name, amends_record_id, created_at, signed_at) select ?::uuid, ?::uuid, 'NOTE', 'x', "
				+ "author_professional_id, 'x', id, now(), now() from encounters.clinical_records where id = ?::uuid",
				UUID.randomUUID().toString(), v.encounter(), foreign)).rootCause().hasMessageContaining("clinical_records_amends_fk");
	}

	@Test
	void hostileTextIsRefused_andClinicalSignsAreNot() throws Exception {
		Visit v = visit();
		for (String bad : new String[] { "<script>alert(1)</script>", "text <img src=x onerror=alert(1)>", "a </b> b",
				"<!-- x -->", "bell\u0007here", "null\u0000byte" }) {
			write(v.clinic().nurse(), v.encounter(), "NOTE", bad, key()).andExpect(status().isUnprocessableContent());
		}
		for (String fine : new String[] { "BP <90 and HR >120", "Hb 8 < 10 g/dl", "x <3", "tab\tand\nnewline" }) {
			write(v.clinic().nurse(), v.encounter(), "NOTE", fine, key()).andExpect(status().isCreated());
		}
		write(v.clinic().nurse(), v.encounter(), "NOTE", "'; drop table encounters.clinical_records; --", key())
				.andExpect(status().isCreated());
		assertThat(jdbc.queryForObject("select count(*) from encounters.clinical_records where encounter_id = ?::uuid", Long.class,
				v.encounter())).isEqualTo(5);
	}

	@Test
	void lengthsAndTypesAreBounded() throws Exception {
		Visit v = visit();
		write(v.clinic().nurse(), v.encounter(), "NOTE", "x".repeat(4000), key()).andExpect(status().isCreated());
		write(v.clinic().nurse(), v.encounter(), "NOTE", "x".repeat(4001), key()).andExpect(status().isUnprocessableContent());
		write(v.clinic().nurse(), v.encounter(), "NOTE", "x".repeat(8001), key()).andExpect(status().isBadRequest());
		write(v.clinic().nurse(), v.encounter(), "NOTE", "   ", key()).andExpect(status().isBadRequest());
		write(v.clinic().nurse(), v.encounter(), "DIAGNOSIS_X", "text", key()).andExpect(status().isUnprocessableContent());
		write(v.clinic().nurse(), v.encounter(), "note", "text", key()).andExpect(status().isBadRequest());
	}

	@Test
	void anEncounterHoldsAtMostOneHundredRecords() throws Exception {
		Visit v = visit();
		jdbc.update("insert into encounters.clinical_records (id, encounter_id, record_type, body_enc, author_professional_id, "
				+ "author_name, created_at, signed_at) select gen_random_uuid(), ?::uuid, 'NOTE', 'x', gen_random_uuid(), 'x', now(), now() "
				+ "from generate_series(1, 100)", v.encounter());
		write(v.clinic().nurse(), v.encounter(), "NOTE", "one too many", key()).andExpect(status().isUnprocessableContent());
	}

	@Test
	void completionRules() throws Exception {
		Visit v = visit();
		complete(v.clinic().nurse(), v.encounter()).andExpect(status().isUnprocessableContent()); // empty
		String first = read(write(v.clinic().nurse(), v.encounter(), "NOTE", "Seen and examined", key()).andExpect(status().isCreated()), "$.id");
		complete(v.clinic().nurse(), v.encounter()).andExpect(status().isOk()).andExpect(jsonPath("$.status").value("COMPLETED"))
				.andExpect(jsonPath("$.completedAt").isNotEmpty());
		complete(v.clinic().nurse(), v.encounter()).andExpect(status().isUnprocessableContent()); // twice
		write(v.clinic().nurse(), v.encounter(), "NOTE", "Late addition", key()).andExpect(status().isUnprocessableContent());
		amend(v.clinic().nurse(), v.encounter(), "NOTE", "Amendment after completion", first).andExpect(status().isCreated());
		assertThat(auditRows("ENCOUNTER_COMPLETED", v.encounter())).isEqualTo(1);
	}

	@Test
	void aRetryDoesNotWriteTwice_andTheKeyRules() throws Exception {
		Visit v = visit();
		String key = key();
		String first = read(write(v.clinic().nurse(), v.encounter(), "NOTE", "Written once", key).andExpect(status().isCreated()), "$.id");
		String again = read(write(v.clinic().nurse(), v.encounter(), "NOTE", "Written once", key).andExpect(status().isCreated()), "$.id");
		assertThat(again).isEqualTo(first);
		assertThat(jdbc.queryForObject("select count(*) from encounters.clinical_records where encounter_id = ?::uuid", Long.class,
				v.encounter())).isEqualTo(1);
		write(v.clinic().nurse(), v.encounter(), "NOTE", "A different note", key).andExpect(status().isUnprocessableContent());
		mvc.perform(json(as(post("/api/v1/encounters/" + v.encounter() + "/records"), v.clinic().nurse()),
				"{\"type\":\"NOTE\",\"body\":\"no key\"}")).andExpect(status().isUnprocessableContent());
		write(v.clinic().nurse(), v.encounter(), "NOTE", "short key", "abc").andExpect(status().isUnprocessableContent());
	}

	@Test
	void unknownFieldsAreRefused_soNobodyChoosesTheAuthorOrTheTime() throws Exception {
		Visit v = visit();
		for (String extra : new String[] { "\"authorName\":\"Dr Someone\"", "\"signedAt\":\"2020-01-01T00:00:00Z\"",
				"\"encounterId\":\"" + UUID.randomUUID() + "\"", "\"professionalId\":\"" + UUID.randomUUID() + "\"" }) {
			mvc.perform(json(as(post("/api/v1/encounters/" + v.encounter() + "/records"), v.clinic().nurse()),
					"{\"type\":\"NOTE\",\"body\":\"text\"," + extra + "}").header("Idempotency-Key", key()))
					.andExpect(status().isBadRequest());
		}
		assertThat(jdbc.queryForObject("select count(*) from encounters.clinical_records where encounter_id = ?::uuid", Long.class,
				v.encounter())).isZero();
	}
}
