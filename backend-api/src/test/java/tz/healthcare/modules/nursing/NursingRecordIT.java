package tz.healthcare.modules.nursing;

import static org.assertj.core.api.Assertions.assertThat;
import static org.assertj.core.api.Assertions.assertThatThrownBy;
import static org.springframework.test.web.servlet.request.MockMvcRequestBuilders.get;
import static org.springframework.test.web.servlet.request.MockMvcRequestBuilders.post;
import static org.springframework.test.web.servlet.result.MockMvcResultMatchers.jsonPath;
import static org.springframework.test.web.servlet.result.MockMvcResultMatchers.status;

import java.util.UUID;

import org.junit.jupiter.api.Test;
import org.springframework.test.context.TestPropertySource;

/** Recording procedures in a consultation (threat model R1 to R8, P7, O2). */
// The limiter is off so many requests from one test user reach the rules under test.
@TestPropertySource(properties = "afya.rate-limit.enabled=false")
class NursingRecordIT extends NursingTestBase {

	private static final String NOTE = "Dressing changed, wound clean.";

	@Test
	void onlyTheResponsibleNurseRecords() throws Exception {
		Visit v = visit();
		String code = code();
		publish(code, standard());
		for (String who : new String[] { v.patient(), newSubject(), officer(), reviewer(), memberOf(v.clinic().facility(), "STAFF"),
				v.clinic().owner() }) {
			perform(who, v.encounter(), performed(code), key()).andExpect(status().isForbidden());
		}
		// A different nurse is a professional, but has no business with this consultation.
		perform(clinic().nurse(), v.encounter(), performed(code), key()).andExpect(status().isNotFound());
		perform(v.clinic().nurse(), UUID.randomUUID().toString(), performed(code), key()).andExpect(status().isNotFound());
		assertThat(count(v.encounter())).isZero();
		perform(v.clinic().nurse(), v.encounter(), performed(code), key()).andExpect(status().isCreated());
		// A suspended nurse is no longer current: nothing can be recorded.
		Visit s = visit();
		mvc.perform(json(as(post("/api/v1/admin/professional-verifications/" + s.clinic().professional() + "/suspension"), officer()),
				"{\"reason\":\"Complaint under investigation\"}")).andExpect(status().isOk());
		perform(s.clinic().nurse(), s.encounter(), performed(code), key()).andExpect(status().isForbidden());
		assertThat(count(s.encounter())).isZero();
	}

	@Test
	void theEncounterAndTheDefinitionMustFit() throws Exception {
		Visit v = visit();
		String ok = code();
		publish(ok, standard());
		// Not published (a draft), retired, or unknown.
		String draftOnly = code();
		draft(reviewer(), draftOnly, standard()).andExpect(status().isCreated());
		perform(v.clinic().nurse(), v.encounter(), performed(draftOnly), key()).andExpect(status().isUnprocessableContent());
		String retired = code();
		retire(reviewer(), publish(retired, standard())).andExpect(status().isOk());
		perform(v.clinic().nurse(), v.encounter(), performed(retired), key()).andExpect(status().isUnprocessableContent());
		perform(v.clinic().nurse(), v.encounter(), performed(code()), key()).andExpect(status().isUnprocessableContent());
		// A profession the definition does not authorise, and a delivery mode it does not offer.
		String midwifeOnly = code();
		publish(midwifeOnly, content("[\"MIDWIFE\"]", "[\"FACILITY\"]", false, BASIC_ITEMS));
		perform(v.clinic().nurse(), v.encounter(), performed(midwifeOnly), key()).andExpect(status().isUnprocessableContent());
		String homeOnly = code();
		publish(homeOnly, content("[\"NURSE\"]", "[\"HOME_VISIT\"]", false, BASIC_ITEMS));
		perform(v.clinic().nurse(), v.encounter(), performed(homeOnly), key()).andExpect(status().isUnprocessableContent());
		// Not a nursing consultation.
		jdbc.update("update encounters.encounters set family = 'CONSULTATION' where id = ?::uuid", v.encounter());
		perform(v.clinic().nurse(), v.encounter(), performed(ok), key()).andExpect(status().isUnprocessableContent());
		jdbc.update("update encounters.encounters set family = 'NURSING' where id = ?::uuid", v.encounter());
		// A completed consultation takes no more procedures.
		write(v.clinic().nurse(), v.encounter(), "NOTE", "Seen and treated.", key()).andExpect(status().isCreated());
		complete(v.clinic().nurse(), v.encounter()).andExpect(status().isOk());
		perform(v.clinic().nurse(), v.encounter(), performed(ok), key()).andExpect(status().isUnprocessableContent());
		assertThat(count(v.encounter())).isZero();
	}

	@Test
	void performedNeedsEveryApplicableCheck() throws Exception {
		Visit v = visit();
		String code = code();
		publish(code, content("[\"NURSE\"]", "[\"FACILITY\"]", true, PATIENT_ITEMS));
		String[][] gaps = {
				{ "false", "true", "true", "true", "true", "true" }, { "true", "false", "true", "true", "true", "true" },
				{ "true", "true", "null", "true", "true", "true" }, { "true", "true", "false", "true", "true", "true" },
				{ "true", "true", "true", "null", "true", "true" }, { "true", "true", "true", "false", "true", "true" },
				{ "true", "true", "true", "true", "false", "true" }, { "true", "true", "true", "true", "true", "false" } };
		for (String[] g : gaps) {
			perform(v.clinic().nurse(), v.encounter(), recordBody(code, "PERFORMED", g[0], g[1], g[2], g[3], g[4], g[5], "\"x\""), key())
					.andExpect(status().isUnprocessableContent());
		}
		assertThat(count(v.encounter())).isZero();
		perform(v.clinic().nurse(), v.encounter(), recordBody(code, "PERFORMED", "true", "true", "true", "true", "true", "true", "\"Done.\""), key())
				.andExpect(status().isCreated()).andExpect(jsonPath("$.prescriptionVerified").value(true))
				.andExpect(jsonPath("$.procedureVersion").value(1));
		// A procedure that needs neither a prescription nor patient items does not ask for them, and stores nothing for them.
		String plain = code();
		publish(plain, standard());
		perform(v.clinic().nurse(), v.encounter(), performed(plain), key()).andExpect(status().isCreated())
				.andExpect(jsonPath("$.prescriptionVerified").doesNotExist()).andExpect(jsonPath("$.patientItemsVerified").doesNotExist());
	}

	@Test
	void decliningAndEscalatingNeedAReason() throws Exception {
		Visit v = visit();
		String code = code();
		publish(code, standard());
		for (String outcome : new String[] { "DECLINED", "ESCALATED" }) {
			perform(v.clinic().nurse(), v.encounter(), recordBody(code, outcome, "false", "false", "null", "null", "false", "false", "null"), key())
					.andExpect(status().isUnprocessableContent());
			perform(v.clinic().nurse(), v.encounter(), recordBody(code, outcome, "false", "false", "null", "null", "false", "false", "\"   \""), key())
					.andExpect(status().isUnprocessableContent());
			perform(v.clinic().nurse(), v.encounter(), recordBody(code, outcome, "false", "false", "null", "null", "false", "false",
					"\"Wound looks infected; sent to the doctor.\""), key()).andExpect(status().isCreated())
					.andExpect(jsonPath("$.outcome").value(outcome));
		}
		// Having declined does not stop the nurse from doing the procedure after the doctor has seen the wound.
		perform(v.clinic().nurse(), v.encounter(), performed(code), key()).andExpect(status().isCreated());
		// The table refuses a "performed" row whose checks are not all true, whatever wrote it.
		assertThatThrownBy(() -> jdbc.update("insert into nursing.procedure_records (id, encounter_id, definition_id, definition_code, "
				+ "definition_version, professional_id, author_name, outcome, suitability_checked, equipment_checked, waste_disposed, "
				+ "instructions_given, note_enc, signed_at) select gen_random_uuid(), encounter_id, definition_id, definition_code, "
				+ "definition_version, professional_id, author_name, 'PERFORMED', false, true, true, true, note_enc, signed_at "
				+ "from nursing.procedure_records where encounter_id = ?::uuid and outcome = 'DECLINED' limit 1", v.encounter()))
				.rootCause().hasMessageContaining("procedure_performed_ck");
	}

	@Test
	void aRecordIsSignedAndEncrypted() throws Exception {
		Visit v = visit();
		String code = code();
		publish(code, standard());
		String id = read(perform(v.clinic().nurse(), v.encounter(), recordBody(code, "PERFORMED", "true", "true", "null", "null", "true", "true",
				"\"Patient tolerated the dressing well\""), key()).andExpect(status().isCreated()), "$.id");
		String stored = jdbc.queryForObject("select note_enc from nursing.procedure_records where id = ?::uuid", String.class, id);
		assertThat(stored).doesNotContain("tolerated");
		assertThatThrownBy(() -> jdbc.update("update nursing.procedure_records set outcome = 'DECLINED' where id = ?::uuid", id))
				.rootCause().hasMessageContaining("append-only");
		assertThatThrownBy(() -> jdbc.update("delete from nursing.procedure_records where id = ?::uuid", id))
				.rootCause().hasMessageContaining("append-only");
		// A ciphertext copied into another row of another encounter cannot be read there.
		Visit other = visit();
		String copied = UUID.randomUUID().toString();
		jdbc.update("insert into nursing.procedure_records (id, encounter_id, definition_id, definition_code, definition_version, "
				+ "professional_id, author_name, outcome, suitability_checked, equipment_checked, waste_disposed, instructions_given, "
				+ "note_enc, signed_at) select ?::uuid, ?::uuid, definition_id, definition_code, definition_version, professional_id, "
				+ "author_name, 'DECLINED', false, false, false, false, note_enc, signed_at from nursing.procedure_records where id = ?::uuid",
				copied, other.encounter(), id);
		assertThat(procedures(other.clinic().nurse(), other.encounter()).andReturn().getResponse().getStatus()).isGreaterThanOrEqualTo(400);
	}

	@Test
	void aRetryAndADuplicateAreRefused() throws Exception {
		Visit v = visit();
		String code = code();
		publish(code, standard());
		String key = key();
		String id = read(perform(v.clinic().nurse(), v.encounter(), performed(code), key).andExpect(status().isCreated()), "$.id");
		// The same request again returns the same record, and writes nothing.
		perform(v.clinic().nurse(), v.encounter(), performed(code), key).andExpect(status().isCreated()).andExpect(jsonPath("$.id").value(id));
		// The same key with a different request is refused.
		perform(v.clinic().nurse(), v.encounter(), recordBody(code, "DECLINED", "false", "false", "null", "null", "false", "false", "\"No\""), key)
				.andExpect(status().isUnprocessableContent());
		// A second "performed" for the same procedure, with a new key, is a conflict.
		perform(v.clinic().nurse(), v.encounter(), performed(code), key()).andExpect(status().isConflict());
		// No key, no write.
		mvc.perform(json(as(post("/api/v1/encounters/" + v.encounter() + "/nursing-procedures"), v.clinic().nurse()), performed(code)))
				.andExpect(status().isUnprocessableContent());
		assertThat(count(v.encounter())).isEqualTo(1L);
	}

	@Test
	void readsFollowTheEncounter_andAreAudited() throws Exception {
		Visit v = visit();
		String code = code();
		publish(code, standard());
		perform(v.clinic().nurse(), v.encounter(), performed(code), key()).andExpect(status().isCreated());
		procedures(v.clinic().nurse(), v.encounter()).andExpect(status().isOk()).andExpect(jsonPath("$.items.length()").value(1))
				.andExpect(jsonPath("$.items[0].note").value(NOTE));
		procedures(v.patient(), v.encounter()).andExpect(status().isOk()).andExpect(jsonPath("$.items[0].procedureCode").value(code));
		for (String who : new String[] { newSubject(), officer(), reviewer(), memberOf(v.clinic().facility(), "STAFF"),
				v.clinic().owner(), patient(), clinic().nurse() }) {
			procedures(who, v.encounter()).andExpect(status().isNotFound());
		}
		procedures(v.patient(), UUID.randomUUID().toString()).andExpect(status().isNotFound());
		mvc.perform(get("/api/v1/encounters/" + v.encounter() + "/nursing-procedures")).andExpect(status().isUnauthorized());
		assertThat(auditRows("NURSING_PROCEDURE_READ", v.encounter())).isEqualTo(2L);
		assertThat(auditRows("NURSING_PROCEDURE_RECORDED", v.encounter())).isEqualTo(1L);
	}

	@Test
	void hostileInputIsRefused() throws Exception {
		Visit v = visit();
		String code = code();
		publish(code, standard());
		String nurse = v.clinic().nurse();
		perform(nurse, v.encounter(), performed(code).replace(NOTE, "<script>alert(1)</script>"), key()).andExpect(status().isUnprocessableContent());
		perform(nurse, v.encounter(), performed(code).replace(NOTE, "bell\\u0007"), key()).andExpect(status().isUnprocessableContent());
		perform(nurse, v.encounter(), performed(code).replace(NOTE, "x".repeat(2001)), key()).andExpect(status().isUnprocessableContent());
		perform(nurse, v.encounter(), performed(code).replace(NOTE, "x".repeat(4001)), key()).andExpect(status().isBadRequest());
		perform(nurse, v.encounter(), performed(code).replace("PERFORMED", "DONE"), key()).andExpect(status().isUnprocessableContent());
		perform(nurse, v.encounter(), performed(code).replace("PERFORMED", "performed"), key()).andExpect(status().isBadRequest());
		perform(nurse, v.encounter(), performed(code).replace("\"suitabilityChecked\":true", "\"suitabilityChecked\":\"yes\""), key())
				.andExpect(status().isBadRequest());
		perform(nurse, v.encounter(), performed(code).replace(code, "X'; DROP TABLE nursing.procedure_records; --"), key())
				.andExpect(status().isBadRequest());
		// Ids and roles are never taken from the body.
		perform(nurse, v.encounter(), performed(code).replace("{", "{\"professionalId\":\"" + UUID.randomUUID() + "\","), key())
				.andExpect(status().isBadRequest());
		perform(nurse, v.encounter(), performed(code).replace("{", "{\"patientId\":\"" + UUID.randomUUID() + "\","), key())
				.andExpect(status().isBadRequest());
		mvc.perform(json(as(post("/api/v1/encounters/not-a-uuid/nursing-procedures"), nurse), performed(code)).header("Idempotency-Key", key()))
				.andExpect(status().isBadRequest());
		assertThat(count(v.encounter())).isZero();
	}

	@Test
	void aNewVersionRetiresTheOldOne_andOldRecordsKeepTheirVersion() throws Exception {
		Visit v = visit();
		String code = code();
		String first = publish(code, standard());
		String record = read(perform(v.clinic().nurse(), v.encounter(), performed(code), key()).andExpect(status().isCreated()), "$.id");
		String author = reviewer();
		String second = read(draft(author, code, standard().replace("Wound dressing", "Wound dressing, revised")).andExpect(status().isCreated()),
				"$.id");
		published(patient(), code).andExpect(jsonPath("$.version").value(1)); // the draft is not visible yet
		approve(reviewer(), second).andExpect(status().isOk()).andExpect(jsonPath("$.version").value(2));
		published(patient(), code).andExpect(jsonPath("$.version").value(2)).andExpect(jsonPath("$.name").value("Wound dressing, revised"));
		mvc.perform(as(get(ADMIN + "/" + first), reviewer())).andExpect(jsonPath("$.status").value("RETIRED"));
		assertThat(jdbc.queryForObject("select count(*) from nursing.procedure_definitions where code = ? and status = 'PUBLISHED'", Long.class, code))
				.isEqualTo(1L);
		procedures(v.clinic().nurse(), v.encounter()).andExpect(jsonPath("$.items[0].id").value(record))
				.andExpect(jsonPath("$.items[0].procedureVersion").value(1));
	}

	@Test
	void everyRouteRefusesAnonymousCallers() throws Exception {
		String id = UUID.randomUUID().toString();
		mvc.perform(get("/api/v1/nursing/procedures")).andExpect(status().isUnauthorized());
		mvc.perform(post("/api/v1/admin/nursing-procedures/" + id + "/approval")).andExpect(status().isUnauthorized());
		mvc.perform(post("/api/v1/admin/nursing-procedures/" + id + "/retirement")).andExpect(status().isUnauthorized());
		mvc.perform(post("/api/v1/encounters/" + id + "/nursing-procedures").contentType("application/json").content("{}"))
				.andExpect(status().isUnauthorized());
	}

	private long count(String encounter) {
		return jdbc.queryForObject("select count(*) from nursing.procedure_records where encounter_id = ?::uuid", Long.class, encounter);
	}
}
