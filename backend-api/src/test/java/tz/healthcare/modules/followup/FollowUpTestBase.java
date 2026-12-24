package tz.healthcare.modules.followup;

import static org.springframework.test.web.servlet.request.MockMvcRequestBuilders.get;
import static org.springframework.test.web.servlet.request.MockMvcRequestBuilders.post;
import static org.springframework.test.web.servlet.result.MockMvcResultMatchers.status;

import java.time.Instant;
import java.util.UUID;

import org.springframework.beans.factory.annotation.Autowired;
import org.springframework.test.web.servlet.ResultActions;

import tz.healthcare.modules.encounter.EncounterTestBase;
import tz.healthcare.shared.crypto.FieldCipher;
import tz.healthcare.shared.security.Role;

/** Set-up for the follow-up tests: a doctor at a consultation clinic, a started consultation, and the calls. */
abstract class FollowUpTestBase extends EncounterTestBase {

	protected static final String CONSULTATION = "[{\"family\":\"CONSULTATION\",\"modes\":[\"FACILITY\"]}]";

	@Autowired
	protected FieldCipher cipher;

	private int made = 0;

	protected Clinic doctorClinic() throws Exception {
		String owner = newSubject();
		String facility = verifiedFacility(owner, CONSULTATION);
		String doctor = newSubject();
		String professional = submittedProfessional(doctor, "MEDICAL_PRACTITIONER");
		verify(professional);
		affiliate(doctor, facility, owner);
		return new Clinic(owner, facility, doctor, professional);
	}

	/** A started consultation: who is in it and the ids. The doctor's sign-in is {@code clinic().nurse()}. */
	public record Consult(Clinic clinic, String patient, String appointment, String encounter) {
		String doctor() {
			return clinic.nurse();
		}
	}

	protected Consult consult() throws Exception {
		return consult(doctorClinic());
	}

	protected Consult consult(Clinic c) throws Exception {
		String patient = patient();
		long startsIn = 300L + 40L * made++;
		String slot = read(mvc.perform(json(as(post("/api/v1/professionals/me/availability"), c.nurse()),
				publishBody(c.facility(), "CONSULTATION", "FACILITY", in(startsIn), in(startsIn + 30), 30)))
				.andExpect(status().isCreated()), "$[0].id");
		String appointment = booked(patient, slot);
		mvc.perform(json(as(post("/api/v1/appointments/" + appointment + "/decision"), c.nurse()), "{\"decision\":\"ACCEPT\"}"))
				.andExpect(status().isOk());
		startsIn(appointment, 5);
		String encounter = read(start(c.nurse(), appointment).andExpect(status().isCreated()), "$.id");
		return new Consult(c, patient, appointment, encounter);
	}

	protected String reviewer() throws Exception {
		String sub = newSubject();
		grant(sub, Role.CLINICAL_REVIEWER);
		return sub;
	}

	protected static String question(String text, String type, String flagOn, Integer atLeast) {
		return "{\"text\":" + jsonString(text) + ",\"type\":\"" + type + "\""
				+ (flagOn == null ? "" : ",\"redFlagOn\":\"" + flagOn + "\"")
				+ (atLeast == null ? "" : ",\"redFlagAtLeast\":" + atLeast) + "}";
	}

	/** A yes or no question that flags on YES, and a pain scale that flags at 7 or more. */
	protected static String standardQuestions() {
		return "[" + question("Do you have a fever today?", "YES_NO", "YES", null) + ","
				+ question("How bad is the pain from 0 to 10?", "SCALE_0_10", null, 7) + ","
				+ question("Anything else you want us to know?", "SHORT_TEXT", null, null) + "]";
	}

	protected static String scheduleBody(Instant due, String questions) {
		return "{\"dueAt\":\"" + due + "\",\"questions\":" + questions + "}";
	}

	protected static String answers(String fever, String pain, String text) {
		return "{\"answers\":[{\"questionId\":\"q1\",\"value\":" + jsonString(fever) + "},{\"questionId\":\"q2\",\"value\":"
				+ jsonString(pain) + "},{\"questionId\":\"q3\",\"value\":" + jsonString(text) + "}]}";
	}

	protected ResultActions open(String sub, String encounter, String title) throws Exception {
		return mvc.perform(json(as(post("/api/v1/encounters/" + encounter + "/care-episode"), sub),
				"{\"title\":" + jsonString(title) + "}"));
	}

	protected String opened(Consult v) throws Exception {
		return read(open(v.doctor(), v.encounter(), "Fever follow-up").andExpect(status().isCreated()), "$.id");
	}

	protected ResultActions schedule(String sub, String episode, String body, String key) throws Exception {
		return mvc.perform(json(as(post("/api/v1/care-episodes/" + episode + "/follow-ups"), sub), body).header("Idempotency-Key", key));
	}

	protected String scheduled(Consult v, String episode) throws Exception {
		return read(schedule(v.doctor(), episode, scheduleBody(Instant.now().plusSeconds(86_400), standardQuestions()), key())
				.andExpect(status().isCreated()), "$.id");
	}

	protected ResultActions respond(String sub, String followUp, String body) throws Exception {
		return mvc.perform(json(as(post("/api/v1/follow-ups/" + followUp + "/responses"), sub), body));
	}

	protected ResultActions review(String sub, String followUp, String body) throws Exception {
		return mvc.perform(json(as(post("/api/v1/follow-ups/" + followUp + "/review"), sub), body));
	}

	protected ResultActions followUp(String sub, String id) throws Exception {
		return mvc.perform(as(get("/api/v1/follow-ups/" + id), sub));
	}

	protected ResultActions mineList(String sub, String query) throws Exception {
		return mvc.perform(as(get("/api/v1/patients/me/follow-ups" + query), sub));
	}

	protected ResultActions assignedList(String sub, String query) throws Exception {
		return mvc.perform(as(get("/api/v1/professionals/me/follow-ups" + query), sub));
	}

	/**
	 * Writes a follow-up directly in the database, due {@code dueInMinutes} from now (negative: already due), to test the
	 * time rules. The database refuses changing a row, and the API refuses a past time, so it is inserted, with the
	 * questions encrypted for that row as the service would.
	 */
	protected String planted(String episode, long dueInMinutes) {
		UUID id = UUID.randomUUID();
		String questions = "[{\"id\":\"q1\",\"text\":\"Do you have a fever today?\",\"type\":\"YES_NO\",\"redFlagOn\":\"YES\"},"
				+ "{\"id\":\"q2\",\"text\":\"How bad is the pain from 0 to 10?\",\"type\":\"SCALE_0_10\",\"redFlagAtLeast\":7},"
				+ "{\"id\":\"q3\",\"text\":\"Anything else you want us to know?\",\"type\":\"SHORT_TEXT\"}]";
		jdbc.update("insert into followup.follow_ups (id, episode_id, channel, due_at, question_count, questions_enc, created_by, created_at) "
				+ "values (?::uuid, ?::uuid, 'IN_APP', now() + (?::int * interval '1 minute'), 3, ?, gen_random_uuid(), now() - interval '30 days')",
				id, episode, dueInMinutes, cipher.encrypt(questions, "followup.questions|" + id));
		return id.toString();
	}

	protected long count(String sql, Object... args) {
		return jdbc.queryForObject(sql, Long.class, args);
	}
}
