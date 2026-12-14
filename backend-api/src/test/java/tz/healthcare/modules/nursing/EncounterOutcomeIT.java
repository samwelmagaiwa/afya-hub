package tz.healthcare.modules.nursing;

import static org.assertj.core.api.Assertions.assertThat;
import static org.springframework.test.web.servlet.request.MockMvcRequestBuilders.post;
import static org.springframework.test.web.servlet.result.MockMvcResultMatchers.status;

import java.util.UUID;

import org.junit.jupiter.api.Test;
import org.springframework.beans.factory.annotation.Autowired;
import org.springframework.test.context.TestPropertySource;

import tz.healthcare.shared.ports.AppointmentOutcomes;

/** Completing a consultation closes its appointment (threat model D9, O1). */
// The limiter is off so many requests from one test user reach the rules under test.
@TestPropertySource(properties = "afya.rate-limit.enabled=false")
class EncounterOutcomeIT extends NursingTestBase {

	@Autowired
	private AppointmentOutcomes outcomes;

	@Test
	void completingTheConsultationCompletesTheAppointment() throws Exception {
		Visit v = visit();
		assertThat(statusOf(v.appointment())).isEqualTo("IN_PROGRESS"); // starting the consultation set it
		write(v.clinic().nurse(), v.encounter(), "NOTE", "Seen and treated.", key()).andExpect(status().isCreated());
		complete(v.clinic().nurse(), v.encounter()).andExpect(status().isOk());
		assertThat(statusOf(v.appointment())).isEqualTo("COMPLETED");
		assertThat(jdbc.queryForObject("select count(*) from appointments.appointment_status_history where appointment_id = ?::uuid "
				+ "and to_status = 'COMPLETED'", Long.class, v.appointment())).isEqualTo(1L);
		assertThat(auditRows("APPOINTMENT_COMPLETED", v.appointment())).isEqualTo(1L);
		// The provider's own outcome call afterwards finds the work already done.
		mvc.perform(json(as(post("/api/v1/appointments/" + v.appointment() + "/outcome"), v.clinic().nurse()), "{\"outcome\":\"NO_SHOW\"}"))
				.andExpect(status().is4xxClientError());
		assertThat(statusOf(v.appointment())).isEqualTo("COMPLETED");
	}

	@Test
	void anAppointmentThatWasCancelledMeanwhileStaysCancelled() throws Exception {
		Visit v = visit();
		write(v.clinic().nurse(), v.encounter(), "NOTE", "Seen.", key()).andExpect(status().isCreated());
		jdbc.update("update appointments.appointments set status = 'CANCELLED' where id = ?::uuid", v.appointment());
		complete(v.clinic().nurse(), v.encounter()).andExpect(status().isOk());
		assertThat(statusOf(v.appointment())).isEqualTo("CANCELLED");
		assertThat(jdbc.queryForObject("select status from encounters.encounters where id = ?::uuid", String.class, v.encounter()))
				.isEqualTo("COMPLETED");
		assertThat(jdbc.queryForObject("select details from audit.audit_events where action = 'ENCOUNTER_COMPLETED' "
				+ "and resource_id = ?", String.class, v.encounter())).contains("UNCHANGED");
	}

	@Test
	void onlyTheAppointmentsOwnProfessionalCanCompleteIt() throws Exception {
		Visit v = visit();
		UUID anotherProfessional = UUID.randomUUID();
		assertThat(outcomes.markCompleted(UUID.fromString(v.appointment()), anotherProfessional, UUID.randomUUID())).isFalse();
		assertThat(statusOf(v.appointment())).isEqualTo("IN_PROGRESS"); // starting the consultation set it
		assertThat(outcomes.markCompleted(UUID.randomUUID(), anotherProfessional, UUID.randomUUID())).isFalse();
		UUID professional = UUID.fromString(v.clinic().professional());
		assertThat(outcomes.markCompleted(UUID.fromString(v.appointment()), professional, UUID.randomUUID())).isTrue();
		assertThat(outcomes.markCompleted(UUID.fromString(v.appointment()), professional, UUID.randomUUID())).isTrue(); // idempotent
		assertThat(jdbc.queryForObject("select count(*) from appointments.appointment_status_history where appointment_id = ?::uuid "
				+ "and to_status = 'COMPLETED'", Long.class, v.appointment())).isEqualTo(1L);
	}
}
