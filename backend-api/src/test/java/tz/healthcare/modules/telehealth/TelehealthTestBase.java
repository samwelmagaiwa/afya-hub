package tz.healthcare.modules.telehealth;

import static org.springframework.test.web.servlet.request.MockMvcRequestBuilders.get;
import static org.springframework.test.web.servlet.request.MockMvcRequestBuilders.post;
import static org.springframework.test.web.servlet.result.MockMvcResultMatchers.status;

import java.time.Duration;
import java.time.Instant;
import java.time.temporal.ChronoUnit;
import java.util.ArrayList;
import java.util.List;
import java.util.UUID;

import org.junit.jupiter.api.BeforeEach;
import org.springframework.beans.factory.annotation.Autowired;
import org.springframework.boot.test.context.TestConfiguration;
import org.springframework.context.annotation.Bean;
import org.springframework.context.annotation.Import;
import org.springframework.context.annotation.Primary;
import org.springframework.test.web.servlet.ResultActions;

import tz.healthcare.modules.appointment.AppointmentTestBase;
import tz.healthcare.modules.telehealth.application.port.VideoProvider;
import tz.healthcare.modules.telehealth.application.service.SessionMaintenance;

/** Set-up for video visit tests: a doctor with remote slots and a confirmed visit, against a recording fake provider. */
@Import(TelehealthTestBase.FakeVideoConfiguration.class)
public abstract class TelehealthTestBase extends AppointmentTestBase {

	/** Stands in for Agora: it remembers what it was asked to do and can be told to refuse or to be switched off. */
	static class FakeVideo implements VideoProvider {

		record Issued(String channel, long uid, Duration lifetime, String token) {
		}

		record Ban(String channel, Long uid, Duration duration) {
		}

		final List<Issued> issued = new ArrayList<>();
		final List<Ban> bans = new ArrayList<>();
		boolean refuseBans;
		boolean off;

		@Override
		public boolean available() {
			return !off;
		}

		@Override
		public String appId() {
			return "test-app-id";
		}

		@Override
		public String joinToken(String channel, long uid, Duration lifetime) {
			String token = "fake-token-" + UUID.randomUUID();
			issued.add(new Issued(channel, uid, lifetime, token));
			return token;
		}

		@Override
		public void ban(String channel, Long uid, Duration duration) {
			if (refuseBans) {
				throw new VideoProviderException("refused by the test");
			}
			bans.add(new Ban(channel, uid, duration));
		}
	}

	@TestConfiguration(proxyBeanMethods = false)
	static class FakeVideoConfiguration {

		@Bean
		@Primary
		FakeVideo fakeVideo() {
			return new FakeVideo();
		}
	}

	@Autowired
	FakeVideo video;

	@Autowired
	protected SessionMaintenance maintenance;

	private int slotsMade;

	@BeforeEach
	void resetTheFake() {
		// Orders left by earlier tests go out first, so each test sees only its own.
		video.refuseBans = false;
		video.off = false;
		while (maintenance.deliverRevocations() > 0) {
			// keep going
		}
		video.bans.clear();
		video.issued.clear();
	}

	protected record Practice(String owner, String facility, String doctor, String professional) {
	}

	protected record Visit(Practice practice, String patient, String appointment, String session) {
		String doctor() {
			return practice.doctor();
		}
	}

	protected Practice practice() throws Exception {
		String owner = newSubject();
		String facility = verifiedFacility(owner, "[{\"family\":\"CONSULTATION\",\"modes\":[\"FACILITY\",\"TELE_CONSULT\"]}]");
		String doctor = newSubject();
		String professional = submittedProfessional(doctor, "MEDICAL_PRACTITIONER");
		verify(professional);
		affiliate(doctor, facility, owner);
		return new Practice(owner, facility, doctor, professional);
	}

	/** A published slot in the given mode, booked by the patient. Not yet accepted. */
	protected String booking(Practice p, String patient, String mode, String dependantId) throws Exception {
		// One clock reading for both ends: two readings can straddle a second and make the slot 30 minutes and 1 second.
		Instant start = Instant.now().truncatedTo(ChronoUnit.SECONDS).plus(300L + 40L * slotsMade++, ChronoUnit.MINUTES);
		String slot = read(mvc.perform(json(as(post("/api/v1/professionals/me/availability"), p.doctor()),
				publishBody(p.facility(), "CONSULTATION", mode, start.toString(),
						start.plus(30, ChronoUnit.MINUTES).toString(), 30)))
				.andExpect(status().isCreated()), "$[0].id");
		String body = "{\"slotId\":\"" + slot + "\""
				+ (dependantId == null ? "" : ",\"dependantId\":\"" + dependantId + "\"") + "}";
		return read(mvc.perform(json(as(post("/api/v1/appointments"), patient), body).header("Idempotency-Key", key()))
				.andExpect(status().isCreated()), "$.id");
	}

	protected void accept(Practice p, String appointment) throws Exception {
		mvc.perform(json(as(post("/api/v1/appointments/" + appointment + "/decision"), p.doctor()),
				"{\"decision\":\"ACCEPT\"}")).andExpect(status().isOk());
	}

	/** A confirmed video appointment that starts in five minutes. */
	protected String confirmedVideo(Practice p, String patient) throws Exception {
		String appointment = booking(p, patient, "TELE_CONSULT", null);
		accept(p, appointment);
		startsIn(appointment, 5);
		return appointment;
	}

	/** A visit whose session the patient has opened. */
	protected Visit visit() throws Exception {
		Practice p = practice();
		String patient = patient();
		String appointment = confirmedVideo(p, patient);
		String session = read(open(patient, appointment).andExpect(status().isOk()), "$.id");
		return new Visit(p, patient, appointment, session);
	}

	protected ResultActions open(String sub, String appointment) throws Exception {
		return mvc.perform(json(as(post("/api/v1/telehealth/sessions"), sub), "{\"appointmentId\":\"" + appointment + "\"}"));
	}

	protected ResultActions state(String sub, String session) throws Exception {
		return mvc.perform(as(get("/api/v1/telehealth/sessions/" + session), sub));
	}

	protected ResultActions wait(String sub, String session) throws Exception {
		return mvc.perform(json(as(post("/api/v1/telehealth/sessions/" + session + "/waiting-room"), sub),
				"{\"limitationsAcknowledged\":true,\"inTanzania\":true}"));
	}

	protected ResultActions call(String sub, String session, String action) throws Exception {
		return mvc.perform(as(post("/api/v1/telehealth/sessions/" + session + "/" + action), sub));
	}

	protected ResultActions end(String sub, String session, String outcome, boolean identity) throws Exception {
		return mvc.perform(json(as(post("/api/v1/telehealth/sessions/" + session + "/end"), sub),
				"{\"outcome\":\"" + outcome + "\",\"identityConfirmed\":" + identity + "}"));
	}

	/** The patient waits, the doctor lets them in. */
	protected void letIn(Visit v) throws Exception {
		wait(v.patient(), v.session()).andExpect(status().isOk());
		call(v.doctor(), v.session(), "admit").andExpect(status().isOk());
	}

	protected String column(String column, String session) {
		return jdbc.queryForObject("select " + column + "::text from telehealth.sessions where id = ?::uuid", String.class,
				session);
	}
}
