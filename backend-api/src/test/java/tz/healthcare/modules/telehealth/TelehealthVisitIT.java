package tz.healthcare.modules.telehealth;

import static org.assertj.core.api.Assertions.assertThat;
import static org.assertj.core.api.Assertions.assertThatThrownBy;
import static org.springframework.test.web.servlet.request.MockMvcRequestBuilders.post;
import static org.springframework.test.web.servlet.result.MockMvcResultMatchers.jsonPath;
import static org.springframework.test.web.servlet.result.MockMvcResultMatchers.status;

import java.time.Duration;
import java.util.Base64;

import org.junit.jupiter.api.Test;
import org.springframework.dao.DataAccessException;

/** The visit itself (PHASE6D threat model): waiting room, admission, tokens, removal and the end. */
class TelehealthVisitIT extends TelehealthTestBase {

	@Test
	void theWholeVisit_fromWaitingRoomToTheEnd() throws Exception {
		Visit v = visit();
		state(v.doctor(), v.session()).andExpect(status().isOk()).andExpect(jsonPath("$.yourRole").value("PROVIDER"))
				.andExpect(jsonPath("$.patientState").value("ABSENT")).andExpect(jsonPath("$.channel").doesNotExist())
				.andExpect(jsonPath("$.mediaKey").doesNotExist());
		wait(v.patient(), v.session()).andExpect(status().isOk()).andExpect(jsonPath("$.patientState").value("WAITING"))
				.andExpect(jsonPath("$.providerName").value("Neema Kimaro"));
		state(v.doctor(), v.session()).andExpect(jsonPath("$.patientState").value("WAITING"));
		call(v.doctor(), v.session(), "admit").andExpect(status().isOk()).andExpect(jsonPath("$.patientState").value("ADMITTED"));

		var doctorJoin = call(v.doctor(), v.session(), "join-token").andExpect(status().isOk())
				.andExpect(jsonPath("$.appId").value("test-app-id")).andExpect(jsonPath("$.mediaEncryptionMode").value("AES_256_GCM2"));
		var patientJoin = call(v.patient(), v.session(), "join-token").andExpect(status().isOk());
		assertThat(read(patientJoin, "$.channel")).isEqualTo(read(doctorJoin, "$.channel")).hasSize(32);
		assertThat(read(patientJoin, "$.mediaKey")).isEqualTo(read(doctorJoin, "$.mediaKey"));
		assertThat(Base64.getDecoder().decode(read(patientJoin, "$.mediaKey"))).hasSize(32);
		assertThat(Base64.getDecoder().decode(read(patientJoin, "$.mediaSalt"))).hasSize(32);
		assertThat(read(patientJoin, "$.uid")).isNotEqualTo("0").isEqualTo(read(doctorJoin, "$.otherUid"));
		assertThat(read(doctorJoin, "$.uid")).isNotEqualTo("0").isEqualTo(read(patientJoin, "$.otherUid"));
		assertThat(video.issued).hasSize(2).allSatisfy(t -> assertThat(t.lifetime()).isEqualTo(Duration.ofMinutes(10)));
		assertThat(column("media_key_enc", v.session())).doesNotContain(read(patientJoin, "$.mediaKey"));

		end(v.doctor(), v.session(), "COMPLETED", true).andExpect(status().isOk()).andExpect(jsonPath("$.status").value("ENDED"))
				.andExpect(jsonPath("$.outcome").value("COMPLETED"));
		assertThat(column("media_key_enc", v.session())).isNull();
		assertThat(column("identity_confirmed", v.session())).isEqualTo("true");
		call(v.patient(), v.session(), "join-token").andExpect(status().isConflict());
		call(v.doctor(), v.session(), "join-token").andExpect(status().isConflict());

		assertThat(maintenance.deliverRevocations()).isEqualTo(1);
		assertThat(video.bans).singleElement().satisfies(b -> {
			assertThat(b.channel()).isEqualTo(read(doctorJoin, "$.channel"));
			assertThat(b.uid()).isNull();
			assertThat(b.duration()).isGreaterThan(Duration.ofMinutes(10)).isLessThanOrEqualTo(Duration.ofMinutes(11));
		});

		assertThat(jdbc.queryForList(
				"select event || ':' || actor_side from telehealth.session_events where session_id = ?::uuid order by id",
				String.class, v.session())).containsExactly("OPENED:PATIENT", "WAITING:PATIENT", "ADMITTED:PROVIDER",
						"TOKEN_ISSUED:PROVIDER", "TOKEN_ISSUED:PATIENT", "ENDED:PROVIDER");
		// Metadata only: no token, key or channel in the audit trail.
		String audited = String.join(" ", jdbc.queryForList(
				"select coalesce(details::text, '') from audit.audit_events where resource_id = ?", String.class, v.session()));
		assertThat(audited).doesNotContain("fake-token", read(patientJoin, "$.mediaKey"), read(patientJoin, "$.channel"));
		assertThat(auditCount("TELEHEALTH_JOIN_TOKEN_ISSUED", userId(v.patient()))).isEqualTo(1);
		assertThat(auditCount("TELEHEALTH_SESSION_ENDED", userId(v.doctor()))).isEqualTo(1);
	}

	@Test
	void thePatientGetsNoToken_untilTheClinicianLetsThemIn() throws Exception {
		Visit v = visit();
		call(v.patient(), v.session(), "join-token").andExpect(status().isUnprocessableContent());
		wait(v.patient(), v.session()).andExpect(status().isOk());
		call(v.patient(), v.session(), "join-token").andExpect(status().isUnprocessableContent());
		assertThat(video.issued).isEmpty();
		// Admitting someone who is not waiting is refused.
		Visit other = visit();
		call(other.doctor(), other.session(), "admit").andExpect(status().isConflict());
	}

	@Test
	void theWaitingRoom_needsTheLimitsAcceptedAndThePatientInTanzania() throws Exception {
		Visit v = visit();
		for (String body : new String[] { "{\"limitationsAcknowledged\":false,\"inTanzania\":true}",
				"{\"limitationsAcknowledged\":true,\"inTanzania\":false}" }) {
			mvc.perform(json(as(post("/api/v1/telehealth/sessions/" + v.session() + "/waiting-room"), v.patient()), body))
					.andExpect(status().isUnprocessableContent());
		}
		mvc.perform(json(as(post("/api/v1/telehealth/sessions/" + v.session() + "/waiting-room"), v.patient()), "{}"))
				.andExpect(status().isBadRequest());
		state(v.doctor(), v.session()).andExpect(jsonPath("$.patientState").value("ABSENT"));
	}

	@Test
	void removingThePatient_revokesTheirNumber_andTheyComeBackAsAnother() throws Exception {
		Visit v = visit();
		letIn(v);
		String before = read(call(v.patient(), v.session(), "join-token").andExpect(status().isOk()), "$.uid");

		call(v.doctor(), v.session(), "remove").andExpect(status().isOk()).andExpect(jsonPath("$.patientState").value("ABSENT"));
		call(v.patient(), v.session(), "join-token").andExpect(status().isUnprocessableContent());
		assertThat(maintenance.deliverRevocations()).isEqualTo(1);
		assertThat(video.bans).singleElement().satisfies(b -> assertThat(b.uid()).isEqualTo(Long.parseLong(before)));

		letIn(v);
		assertThat(read(call(v.patient(), v.session(), "join-token").andExpect(status().isOk()), "$.uid"))
				.isNotEqualTo(before);
	}

	@Test
	void anUnacceptedRemoval_isRetried_andGivenUpOnlyWhenNoTokenCanBeAlive() throws Exception {
		Visit v = visit();
		video.refuseBans = true;
		end(v.doctor(), v.session(), "NOT_HELD", false).andExpect(status().isOk());
		assertThat(maintenance.deliverRevocations()).isZero();
		var row = "select attempts, result from telehealth.revocations where session_id = ?::uuid";
		assertThat(jdbc.queryForMap(row, v.session())).containsEntry("attempts", 1).containsEntry("result", null);

		// A second in the past: the database's clock, used here, need not agree with the application's to the millisecond.
		jdbc.update(
				"update telehealth.revocations set next_attempt_at = now() - interval '1 second' where session_id = ?::uuid",
				v.session());
		video.refuseBans = false;
		assertThat(maintenance.deliverRevocations()).isEqualTo(1);
		assertThat(jdbc.queryForMap(row, v.session())).containsEntry("result", "DONE");

		Visit late = visit();
		video.refuseBans = true;
		end(late.doctor(), late.session(), "NOT_HELD", false).andExpect(status().isOk());
		jdbc.update("update telehealth.revocations set expires_at = now() - interval '1 second' where session_id = ?::uuid",
				late.session());
		assertThat(maintenance.deliverRevocations()).isZero();
		assertThat(jdbc.queryForMap(row, late.session())).containsEntry("result", "EXPIRED");
		assertThat(jdbc.queryForObject(
				"select count(*) from audit.audit_events where action = 'TELEHEALTH_REVOCATION_EXPIRED' and resource_id = ?",
				Long.class, late.session())).isEqualTo(1);
	}

	@Test
	void completingTheConsultationRecordDuringTheCall_neitherCutsItNorLosesItsOutcome() throws Exception {
		Visit v = visit();
		letIn(v);
		call(v.patient(), v.session(), "join-token").andExpect(status().isOk());
		completeConsultationRecord(v);

		maintenance.endSessionsThatNoLongerQualify();
		assertThat(column("status", v.session())).isEqualTo("OPEN");
		call(v.patient(), v.session(), "join-token").andExpect(status().isOk());
		call(v.doctor(), v.session(), "join-token").andExpect(status().isOk());
		open(v.patient(), v.appointment()).andExpect(status().isOk()).andExpect(jsonPath("$.id").value(v.session()));
		end(v.doctor(), v.session(), "COMPLETED", true).andExpect(status().isOk());
		assertThat(column("identity_confirmed", v.session())).isEqualTo("true");
		// No further visit is opened for a completed appointment.
		open(v.doctor(), v.appointment()).andExpect(status().isUnprocessableContent());

		// Left open, it still ends with its window.
		Visit late = visit();
		completeConsultationRecord(late);
		startsIn(late.appointment(), -90);
		call(late.doctor(), late.session(), "join-token").andExpect(status().isUnprocessableContent());
		maintenance.endSessionsThatNoLongerQualify();
		assertThat(column("outcome", late.session())).isEqualTo("WINDOW_CLOSED");
	}

	private void completeConsultationRecord(Visit v) throws Exception {
		String encounter = read(mvc.perform(as(post("/api/v1/appointments/" + v.appointment() + "/encounter"), v.doctor()))
				.andExpect(status().is2xxSuccessful()), "$.id");
		mvc.perform(json(as(post("/api/v1/encounters/" + encounter + "/records"), v.doctor()),
				"{\"type\":\"NOTE\",\"body\":\"Seen by video\"}").header("Idempotency-Key", key()))
				.andExpect(status().isCreated());
		mvc.perform(as(post("/api/v1/encounters/" + encounter + "/completion"), v.doctor())).andExpect(status().isOk());
	}

	@Test
	void completion_needsTheIdentityCheckAndAPatientWhoWasLetIn() throws Exception {
		Visit v = visit();
		end(v.doctor(), v.session(), "COMPLETED", true).andExpect(status().isUnprocessableContent());
		letIn(v);
		end(v.doctor(), v.session(), "COMPLETED", false).andExpect(status().isUnprocessableContent());
		end(v.doctor(), v.session(), "NEEDS_IN_PERSON", false).andExpect(status().isUnprocessableContent());
		// A platform outcome cannot be chosen by a caller, and unknown fields are refused.
		end(v.doctor(), v.session(), "WINDOW_CLOSED", true).andExpect(status().isBadRequest());
		mvc.perform(json(as(post("/api/v1/telehealth/sessions/" + v.session() + "/end"), v.doctor()),
				"{\"outcome\":\"NOT_HELD\",\"identityConfirmed\":false,\"channel\":\"mine\"}")).andExpect(status().isBadRequest());
		end(v.doctor(), v.session(), "NEEDS_IN_PERSON", true).andExpect(status().isOk());
	}

	@Test
	void afterASessionEnds_onlyTheClinicianOpensAnother_andOnlySoMany() throws Exception {
		Visit v = visit();
		assertThat(read(open(v.doctor(), v.appointment()).andExpect(status().isOk()), "$.id")).isEqualTo(v.session());
		end(v.doctor(), v.session(), "TECHNICAL_FAILURE", false).andExpect(status().isOk());
		open(v.patient(), v.appointment()).andExpect(status().isConflict());
		String session = v.session();
		for (int i = 2; i <= 5; i++) {
			String next = read(open(v.doctor(), v.appointment()).andExpect(status().isOk()), "$.id");
			assertThat(next).isNotEqualTo(session);
			assertThat(column("channel", next)).isNotEqualTo(column("channel", session));
			session = next;
			end(v.doctor(), session, "TECHNICAL_FAILURE", false).andExpect(status().isOk());
		}
		open(v.doctor(), v.appointment()).andExpect(status().isUnprocessableContent());
	}

	@Test
	void connectionProblems_areAFixedList_andBounded() throws Exception {
		Visit v = visit();
		for (int i = 0; i < 22; i++) {
			mvc.perform(json(as(post("/api/v1/telehealth/sessions/" + v.session() + "/connection-problems"), v.patient()),
					"{\"problem\":\"NETWORK_LOST\"}")).andExpect(status().isNoContent());
		}
		mvc.perform(json(as(post("/api/v1/telehealth/sessions/" + v.session() + "/connection-problems"), v.patient()),
				"{\"problem\":\"my head hurts\"}")).andExpect(status().isBadRequest());
		assertThat(jdbc.queryForObject(
				"select count(*) from telehealth.session_events where session_id = ?::uuid and event = 'CONNECTION_PROBLEM'",
				Long.class, v.session())).isEqualTo(20);
	}

	@Test
	void theEventHistory_cannotBeRewritten() throws Exception {
		Visit v = visit();
		assertThatThrownBy(() -> jdbc.update("update telehealth.session_events set code = 'x' where session_id = ?::uuid",
				v.session())).isInstanceOf(DataAccessException.class);
		assertThatThrownBy(() -> jdbc.update("delete from telehealth.session_events where session_id = ?::uuid", v.session()))
				.isInstanceOf(DataAccessException.class);
	}

	@Test
	void whenVideoIsSwitchedOff_nothingIsOpenedOrIssued() throws Exception {
		Practice p = practice();
		String patient = patient();
		String appointment = confirmedVideo(p, patient);
		video.off = true;
		open(patient, appointment).andExpect(status().isServiceUnavailable());
		video.off = false;
		String session = read(open(patient, appointment).andExpect(status().isOk()), "$.id");
		video.off = true;
		call(p.doctor(), session, "join-token").andExpect(status().isServiceUnavailable());
		wait(patient, session).andExpect(status().isServiceUnavailable());
		// Someone outside the appointment still learns nothing.
		call(newSubject(), session, "join-token").andExpect(status().isNotFound());
		open(newSubject(), appointment).andExpect(status().isNotFound());
		assertThat(video.issued).isEmpty();
	}
}
