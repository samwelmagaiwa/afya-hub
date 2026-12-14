package tz.healthcare.modules.appointment;

import static org.assertj.core.api.Assertions.assertThat;
import static org.assertj.core.api.Assertions.assertThatThrownBy;
import static org.springframework.test.web.servlet.request.MockMvcRequestBuilders.get;
import static org.springframework.test.web.servlet.request.MockMvcRequestBuilders.post;
import static org.springframework.test.web.servlet.result.MockMvcResultMatchers.jsonPath;
import static org.springframework.test.web.servlet.result.MockMvcResultMatchers.status;

import java.util.UUID;

import org.junit.jupiter.api.Test;
import org.springframework.beans.factory.annotation.Autowired;
import org.springframework.test.context.TestPropertySource;
import org.springframework.test.web.servlet.ResultActions;

import tz.healthcare.modules.appointment.application.service.AppointmentService;

/** Every state and every action (threat model S4, S15, S19; D6, D10). */
// The limiter is off so many requests from one test user reach the rules under test; AppointmentLimitsIT proves the limits.
@TestPropertySource(properties = "afya.rate-limit.enabled=false")
class AppointmentLifecycleIT extends AppointmentTestBase {

	@Autowired
	AppointmentService appointments;

	private ResultActions decide(String sub, String id, String decision) throws Exception {
		return mvc.perform(json(as(post("/api/v1/appointments/" + id + "/decision"), sub), "{\"decision\":\"" + decision + "\"}"));
	}

	private ResultActions outcome(String sub, String id, String outcome) throws Exception {
		return mvc.perform(json(as(post("/api/v1/appointments/" + id + "/outcome"), sub), "{\"outcome\":\"" + outcome + "\"}"));
	}

	private ResultActions cancel(String sub, String id) throws Exception {
		return mvc.perform(json(as(post("/api/v1/appointments/" + id + "/cancel"), sub), ""));
	}

	private void startedAnHourAgo(String id) {
		jdbc.update("update appointments.slots set starts_at = now() - interval '1 hour', ends_at = now() - interval '30 minutes' "
				+ "where id = (select slot_id from appointments.appointments where id = ?::uuid)", id);
		jdbc.update("update appointments.appointments set starts_at = now() - interval '1 hour', ends_at = now() - interval '30 minutes' "
				+ "where id = ?::uuid", id);
	}

	private String statusOf(String id) {
		return jdbc.queryForObject("select status from appointments.appointments where id = ?::uuid", String.class, id);
	}

	private long history(String id) {
		return jdbc.queryForObject("select count(*) from appointments.appointment_status_history where appointment_id = ?::uuid",
				Long.class, id);
	}

	@Test
	void theProviderAccepts_thenMarksItCompletedAfterItStarted() throws Exception {
		Clinic c = clinic();
		String patient = patient();
		String id = booked(patient, oneSlot(c, 120));
		decide(c.nurse(), id, "ACCEPT").andExpect(status().isOk()).andExpect(jsonPath("$.status").value("CONFIRMED"));
		outcome(c.nurse(), id, "COMPLETED").andExpect(status().isUnprocessableContent()); // not started yet
		startedAnHourAgo(id);
		outcome(c.nurse(), id, "COMPLETED").andExpect(status().isOk()).andExpect(jsonPath("$.status").value("COMPLETED"));
		assertThat(history(id)).isEqualTo(3);
		assertThat(auditCount("APPOINTMENT_CONFIRMED", userId(c.nurse()))).isEqualTo(1);
		assertThat(auditCount("APPOINTMENT_COMPLETED", userId(c.nurse()))).isEqualTo(1);
	}

	@Test
	void aNoShowIsRecordedTheSameWay() throws Exception {
		Clinic c = clinic();
		String id = booked(patient(), oneSlot(c, 120));
		decide(c.nurse(), id, "ACCEPT").andExpect(status().isOk());
		startedAnHourAgo(id);
		outcome(c.nurse(), id, "NO_SHOW").andExpect(status().isOk()).andExpect(jsonPath("$.status").value("NO_SHOW"));
	}

	@Test
	void theProviderDeclines_andTheSlotIsOfferedAgain() throws Exception {
		Clinic c = clinic();
		String slot = oneSlot(c, 120);
		String id = booked(patient(), slot);
		decide(c.nurse(), id, "DECLINE").andExpect(status().isOk()).andExpect(jsonPath("$.status").value("CANCELLED"))
				.andExpect(jsonPath("$.statusReason").value("PROVIDER_DECLINED"));
		mvc.perform(as(get("/api/v1/discovery/providers/" + c.professional() + "/slots"), patient()))
				.andExpect(jsonPath("$.items.length()").value(1));
		booked(patient(), slot); // someone else can now book it
	}

	@Test
	void eitherSideCancels_withTheRightReason_andCancellingTwiceChangesNothing() throws Exception {
		Clinic c = clinic();
		String patient = patient();
		String byPatient = booked(patient, oneSlot(c, 120));
		cancel(patient, byPatient).andExpect(status().isOk()).andExpect(jsonPath("$.statusReason").value("PATIENT_REQUEST"));
		long before = history(byPatient);
		cancel(patient, byPatient).andExpect(status().isOk()).andExpect(jsonPath("$.status").value("CANCELLED"));
		assertThat(history(byPatient)).isEqualTo(before);

		String byProvider = booked(patient, oneSlot(c, 240));
		decide(c.nurse(), byProvider, "ACCEPT").andExpect(status().isOk());
		cancel(c.nurse(), byProvider).andExpect(status().isOk()).andExpect(jsonPath("$.statusReason").value("PROVIDER_REQUEST"));
	}

	@Test
	void everyIllegalMove_isRefused_andChangesNothing() throws Exception {
		Clinic c = clinic();
		String patient = patient();
		String id = booked(patient, oneSlot(c, 120));
		outcome(c.nurse(), id, "COMPLETED").andExpect(status().isUnprocessableContent()); // pending cannot be completed
		decide(c.nurse(), id, "ACCEPT").andExpect(status().isOk());
		decide(c.nurse(), id, "ACCEPT").andExpect(status().isUnprocessableContent());      // twice
		decide(c.nurse(), id, "DECLINE").andExpect(status().isUnprocessableContent());     // a confirmed one is cancelled instead
		startedAnHourAgo(id);
		outcome(c.nurse(), id, "COMPLETED").andExpect(status().isOk());
		outcome(c.nurse(), id, "NO_SHOW").andExpect(status().isUnprocessableContent());    // already completed
		cancel(patient, id).andExpect(status().isUnprocessableContent());                  // started: too late
		assertThat(statusOf(id)).isEqualTo("COMPLETED");

		// words that are not decisions or outcomes never reach the service
		for (String bad : new String[] { "\"decision\":\"CONFIRMED\"", "\"decision\":\"accept\"", "\"decision\":null", "\"x\":1" }) {
			mvc.perform(json(as(post("/api/v1/appointments/" + id + "/decision"), c.nurse()), "{" + bad + "}"))
					.andExpect(status().isBadRequest());
		}
		for (String bad : new String[] { "\"outcome\":\"PENDING_PROVIDER\"", "\"outcome\":\"CANCELLED\"", "{}" }) {
			mvc.perform(json(as(post("/api/v1/appointments/" + id + "/outcome"), c.nurse()), bad.startsWith("{") ? bad : "{" + bad + "}"))
					.andExpect(status().isBadRequest());
		}
	}

	@Test
	void aPatientCannotActAsTheProvider_andAnotherProviderCannotTouchIt() throws Exception {
		Clinic c = clinic();
		String patient = patient();
		String id = booked(patient, oneSlot(c, 120));
		decide(patient, id, "ACCEPT").andExpect(status().isForbidden());
		outcome(patient, id, "COMPLETED").andExpect(status().isForbidden());
		Clinic other = clinic();
		decide(other.nurse(), id, "ACCEPT").andExpect(status().isNotFound());
		decide(other.nurse(), id, "DECLINE").andExpect(status().isNotFound());
		outcome(other.nurse(), id, "COMPLETED").andExpect(status().isNotFound());
		cancel(other.nurse(), id).andExpect(status().isNotFound());
		cancel(patient(), id).andExpect(status().isNotFound());
		cancel(newSubject(), id).andExpect(status().isNotFound());
		decide(newSubject(), id, "ACCEPT").andExpect(status().isForbidden());
		assertThat(statusOf(id)).isEqualTo("PENDING_PROVIDER");
		assertThat(history(id)).isEqualTo(1);
	}

	@Test
	void aSuspendedProvider_cannotAccept_butCanStillDeclineAndCancelToReleaseThePatient() throws Exception {
		Clinic c = clinic();
		String patient = patient();
		String toAccept = booked(patient, oneSlot(c, 120));
		String toDecline = booked(patient, oneSlot(c, 240));
		jdbc.update("update professionals.professional_profiles set profile_status = 'SUSPENDED' where id = ?::uuid", c.professional());
		decide(c.nurse(), toAccept, "ACCEPT").andExpect(status().isForbidden());
		decide(c.nurse(), toDecline, "DECLINE").andExpect(status().isOk()).andExpect(jsonPath("$.status").value("CANCELLED"));
		cancel(c.nurse(), toAccept).andExpect(status().isOk());
	}

	@Test
	void anUnansweredRequestExpires_andFreesTheSlot() throws Exception {
		Clinic c = clinic();
		String slot = oneSlot(c, 120);
		String id = booked(patient(), slot);
		jdbc.update("update appointments.appointments set created_at = now() - interval '13 hours' where id = ?::uuid", id);
		decide(c.nurse(), id, "ACCEPT").andExpect(status().isUnprocessableContent()); // too late even before the sweep runs
		assertThat(appointments.expireOverdue()).isGreaterThanOrEqualTo(1);
		assertThat(statusOf(id)).isEqualTo("EXPIRED");
		assertThat(jdbc.queryForObject("select status_reason from appointments.appointments where id = ?::uuid", String.class, id))
				.isEqualTo("NO_RESPONSE");
		assertThat(history(id)).isEqualTo(2);
		assertThat(appointments.expireOverdue()).isZero(); // nothing left to do: running twice is harmless
		booked(patient(), slot); // the slot can be booked again
	}

	@Test
	void aRequestWhoseSlotStartedWithoutAnAnswer_expiresToo() throws Exception {
		Clinic c = clinic();
		String id = booked(patient(), oneSlot(c, 120));
		startedAnHourAgo(id);
		appointments.expireOverdue();
		assertThat(statusOf(id)).isEqualTo("EXPIRED");
	}

	@Test
	void theHistoryCannotBeChanged_evenByTheDatabaseOwner() throws Exception {
		Clinic c = clinic();
		String id = booked(patient(), oneSlot(c, 120));
		assertThatThrownBy(() -> jdbc.update("update appointments.appointment_status_history set to_status = 'COMPLETED' where appointment_id = ?::uuid", id))
				.rootCause().hasMessageContaining("append-only");
		assertThatThrownBy(() -> jdbc.update("delete from appointments.appointment_status_history where appointment_id = ?::uuid", id))
				.rootCause().hasMessageContaining("append-only");
		assertThat(history(id)).isEqualTo(1);
	}

	@Test
	void aBadStatusFilter_orPeriod_isRefused() throws Exception {
		String patient = patient();
		for (String q : new String[] { "?status=nonsense", "?status=ARCHIVED", "?size=0", "?size=1000", "?from=junk",
				"?from=2030-01-01T00:00:00Z&to=2029-01-01T00:00:00Z", "?from=9999-12-31T00:00:00Z" }) {
			int s = mvc.perform(as(get("/api/v1/appointments" + q), patient)).andReturn().getResponse().getStatus();
			assertThat(s).as(q).isIn(400, 422);
		}
		mvc.perform(as(get("/api/v1/appointments/" + UUID.randomUUID() + "x"), patient)).andExpect(status().isBadRequest());
	}
}
