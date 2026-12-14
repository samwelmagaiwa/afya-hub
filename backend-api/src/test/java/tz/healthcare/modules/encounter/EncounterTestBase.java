package tz.healthcare.modules.encounter;

import static org.springframework.test.web.servlet.request.MockMvcRequestBuilders.get;
import static org.springframework.test.web.servlet.request.MockMvcRequestBuilders.post;
import static org.springframework.test.web.servlet.result.MockMvcResultMatchers.status;

import org.springframework.test.web.servlet.ResultActions;

import tz.healthcare.modules.appointment.AppointmentTestBase;

/** Set-up for the encounter tests: a confirmed appointment inside the start window, and the encounter calls. */
public abstract class EncounterTestBase extends AppointmentTestBase {

	private int made = 0;

	/** A confirmed appointment with this patient that starts in five minutes. Slots are spaced so none overlap. */
	protected String confirmed(Clinic c, String patientSub) throws Exception {
		return confirmed(c, patientSub, 5);
	}

	/** A confirmed appointment that starts this many minutes from now (negative: already started). */
	protected String confirmed(Clinic c, String patientSub, int startsInMinutes) throws Exception {
		String id = booked(patientSub, oneSlot(c, 300L + 40L * made++));
		mvc.perform(json(as(post("/api/v1/appointments/" + id + "/decision"), c.nurse()), "{\"decision\":\"ACCEPT\"}"))
				.andExpect(status().isOk());
		startsIn(id, startsInMinutes);
		return id;
	}

	protected ResultActions start(String sub, String appointment) throws Exception {
		return mvc.perform(as(post("/api/v1/appointments/" + appointment + "/encounter"), sub));
	}

	/** A started encounter and who is in it. */
	public record Visit(Clinic clinic, String patient, String appointment, String encounter) {
	}

	protected Visit visit() throws Exception {
		Clinic c = clinic();
		String patient = patient();
		String appointment = confirmed(c, patient);
		String encounter = read(start(c.nurse(), appointment).andExpect(status().isCreated()), "$.id");
		return new Visit(c, patient, appointment, encounter);
	}

	protected ResultActions write(String sub, String encounter, String type, String body, String key) throws Exception {
		return mvc.perform(json(as(post("/api/v1/encounters/" + encounter + "/records"), sub),
				"{\"type\":\"" + type + "\",\"body\":" + jsonString(body) + "}").header("Idempotency-Key", key));
	}

	protected ResultActions amend(String sub, String encounter, String type, String body, String amends) throws Exception {
		return mvc.perform(json(as(post("/api/v1/encounters/" + encounter + "/records"), sub),
				"{\"type\":\"" + type + "\",\"body\":" + jsonString(body) + ",\"amendsRecordId\":\"" + amends + "\"}")
				.header("Idempotency-Key", key()));
	}

	protected ResultActions records(String sub, String encounter) throws Exception {
		return mvc.perform(as(get("/api/v1/encounters/" + encounter + "/records"), sub));
	}

	protected ResultActions complete(String sub, String encounter) throws Exception {
		return mvc.perform(as(post("/api/v1/encounters/" + encounter + "/completion"), sub));
	}

	protected static String jsonString(String text) {
		StringBuilder out = new StringBuilder("\"");
		for (char ch : text.toCharArray()) {
			switch (ch) {
				case '\\' -> out.append("\\\\");
				case '"' -> out.append("\\\"");
				case '\n' -> out.append("\\n");
				case '\r' -> out.append("\\r");
				case '\t' -> out.append("\\t");
				default -> out.append(ch < 0x20 ? String.format("\\u%04x", (int) ch) : String.valueOf(ch));
			}
		}
		return out.append('"').toString();
	}

	protected long auditRows(String action, String encounter) {
		return jdbc.queryForObject("select count(*) from audit.audit_events where action = ? and resource_id = ?", Long.class,
				action, encounter);
	}
}
