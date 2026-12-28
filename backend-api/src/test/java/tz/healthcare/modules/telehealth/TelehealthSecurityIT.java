package tz.healthcare.modules.telehealth;

import static org.assertj.core.api.Assertions.assertThat;
import static org.springframework.test.web.servlet.request.MockMvcRequestBuilders.post;
import static org.springframework.test.web.servlet.result.MockMvcResultMatchers.jsonPath;
import static org.springframework.test.web.servlet.result.MockMvcResultMatchers.status;

import java.util.UUID;

import org.junit.jupiter.api.Test;

import tz.healthcare.shared.security.Role;

/** Who may not (PHASE6D threat model F1, F2, F4, F5, F8). */
class TelehealthSecurityIT extends TelehealthTestBase {

	@Test
	void nobodyOutsideTheAppointment_learnsThatTheVisitExists() throws Exception {
		Visit v = visit();
		letIn(v);
		String stranger = patient();
		Practice elsewhere = practice();
		String admin = newSubject();
		grant(admin, Role.PLATFORM_ADMIN);
		String facilityAdmin = memberOf(v.practice().facility(), "ADMIN");
		for (String outsider : new String[] { newSubject(), stranger, elsewhere.doctor(), v.practice().owner(),
				facilityAdmin, admin }) {
			open(outsider, v.appointment()).andExpect(status().isNotFound());
			state(outsider, v.session()).andExpect(status().isNotFound());
			wait(outsider, v.session()).andExpect(status().isNotFound());
			call(outsider, v.session(), "admit").andExpect(status().isNotFound());
			call(outsider, v.session(), "remove").andExpect(status().isNotFound());
			call(outsider, v.session(), "join-token").andExpect(status().isNotFound());
			end(outsider, v.session(), "NOT_HELD", false).andExpect(status().isNotFound());
		}
		assertThat(video.issued).isEmpty();
		state(v.patient(), v.session()).andExpect(jsonPath("$.status").value("OPEN"));
		mvc.perform(post("/api/v1/telehealth/sessions/" + v.session() + "/join-token")).andExpect(status().isUnauthorized());
		state(v.patient(), UUID.randomUUID().toString()).andExpect(status().isNotFound());
	}

	@Test
	void thePatientCannotDoWhatIsTheCliniciansToDo() throws Exception {
		Visit v = visit();
		wait(v.patient(), v.session()).andExpect(status().isOk());
		call(v.patient(), v.session(), "admit").andExpect(status().isForbidden());
		call(v.patient(), v.session(), "remove").andExpect(status().isForbidden());
		end(v.patient(), v.session(), "NOT_HELD", false).andExpect(status().isForbidden());
		wait(v.doctor(), v.session()).andExpect(status().isForbidden());
	}

	@Test
	void onlyAConfirmedVideoAppointmentInItsWindow_hasAVisit() throws Exception {
		Practice p = practice();
		String patient = patient();
		String pending = booking(p, patient, "TELE_CONSULT", null);
		startsIn(pending, 5);
		open(patient, pending).andExpect(status().isUnprocessableContent());
		startsIn(pending, 500);   // out of the way: one professional's slots never overlap

		String inPerson = booking(p, patient, "FACILITY", null);
		accept(p, inPerson);
		startsIn(inPerson, 5);
		open(patient, inPerson).andExpect(status().isUnprocessableContent());
		startsIn(inPerson, 600);

		String video = confirmedVideo(p, patient);
		startsIn(video, 120);
		open(patient, video).andExpect(status().isUnprocessableContent());
		startsIn(video, -70);   // ended 40 minutes ago; the window stays open for 30
		open(patient, video).andExpect(status().isUnprocessableContent());
		startsIn(video, -20);
		open(patient, video).andExpect(status().isOk());
		open(patient, UUID.randomUUID().toString()).andExpect(status().isNotFound());
	}

	@Test
	void aCancelledAppointment_givesNoMoreTokens_andTheVisitIsEnded() throws Exception {
		Visit v = visit();
		letIn(v);
		call(v.patient(), v.session(), "join-token").andExpect(status().isOk());
		mvc.perform(as(post("/api/v1/appointments/" + v.appointment() + "/cancel"), v.patient())).andExpect(status().isOk());

		call(v.patient(), v.session(), "join-token").andExpect(status().isUnprocessableContent());
		call(v.doctor(), v.session(), "join-token").andExpect(status().isUnprocessableContent());
		maintenance.endSessionsThatNoLongerQualify();
		assertThat(column("outcome", v.session())).isEqualTo("APPOINTMENT_CHANGED");
		maintenance.deliverRevocations();
		assertThat(video.bans).anySatisfy(b -> assertThat(b.channel()).isEqualTo(column("channel", v.session())));
	}

	@Test
	void aSessionLeftOpen_isEndedWhenItsWindowCloses() throws Exception {
		Visit v = visit();
		maintenance.endSessionsThatNoLongerQualify();
		assertThat(column("status", v.session())).isEqualTo("OPEN");
		startsIn(v.appointment(), -90);
		maintenance.endSessionsThatNoLongerQualify();
		assertThat(column("outcome", v.session())).isEqualTo("WINDOW_CLOSED");
	}

	@Test
	void aSuspendedClinician_losesTheVisit() throws Exception {
		Visit v = visit();
		letIn(v);
		mvc.perform(json(as(post("/api/v1/admin/professional-verifications/" + v.practice().professional() + "/suspension"),
				officer()), "{\"reason\":\"Registration under investigation\"}")).andExpect(status().isOk());

		call(v.doctor(), v.session(), "join-token").andExpect(status().isNotFound());
		maintenance.endSessionsThatNoLongerQualify();
		assertThat(column("outcome", v.session())).isEqualTo("PROVIDER_INELIGIBLE");
		call(v.patient(), v.session(), "join-token").andExpect(status().isConflict());
	}

	@Test
	void aGuardianJoinsForADependant_onlyWhileTheAuthorityHolds() throws Exception {
		Practice p = practice();
		String guardian = patient();
		String child = dependantOf(guardian);
		String appointment = booking(p, guardian, "TELE_CONSULT", child);
		accept(p, appointment);
		startsIn(appointment, 5);
		String session = read(open(guardian, appointment).andExpect(status().isOk())
				.andExpect(jsonPath("$.patientRelationship").value("CHILD")), "$.id");

		jdbc.update("update patients.dependants set valid_until = current_date - 2 where id = ?::uuid", child);
		state(guardian, session).andExpect(status().isNotFound());
		wait(guardian, session).andExpect(status().isNotFound());
		call(guardian, session, "join-token").andExpect(status().isNotFound());
	}
}
