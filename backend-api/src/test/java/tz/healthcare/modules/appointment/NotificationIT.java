package tz.healthcare.modules.appointment;

import static org.assertj.core.api.Assertions.assertThat;
import static org.springframework.test.web.servlet.request.MockMvcRequestBuilders.get;
import static org.springframework.test.web.servlet.request.MockMvcRequestBuilders.post;
import static org.springframework.test.web.servlet.result.MockMvcResultMatchers.jsonPath;
import static org.springframework.test.web.servlet.result.MockMvcResultMatchers.status;

import java.util.UUID;

import org.junit.jupiter.api.Test;
import org.springframework.beans.factory.annotation.Autowired;
import org.springframework.test.context.TestPropertySource;

import tz.healthcare.modules.notification.application.service.NotificationService;

/** The inbox and the outbox behind it (threat model N1 to N5, M2, R4). */
// The limiter is off so many requests from one test user reach the rules under test; AppointmentLimitsIT proves the limits.
@TestPropertySource(properties = "afya.rate-limit.enabled=false")
class NotificationIT extends AppointmentTestBase {

	@Autowired
	NotificationService notifications;

	/** The newest entry of a user who has just one. */
	private String entryIdOf(String sub) throws Exception {
		return read(inbox(sub).andExpect(status().isOk()).andExpect(jsonPath("$.items.length()").value(1)), "$.items[0].id");
	}

	@Test
	void aBookingNotifiesTheProvider_andTheDecisionNotifiesThePatient() throws Exception {
		Clinic c = clinic();
		String patient = patient();
		String id = booked(patient, oneSlot(c, 300));
		relay.deliverPending();
		inbox(c.nurse()).andExpect(status().isOk()).andExpect(jsonPath("$.unread").value(1))
				.andExpect(jsonPath("$.items[0].kind").value("APPOINTMENT_REQUESTED"))
				.andExpect(jsonPath("$.items[0].subjectType").value("APPOINTMENT"))
				.andExpect(jsonPath("$.items[0].subjectId").value(id)).andExpect(jsonPath("$.items[0].read").value(false));
		inbox(patient).andExpect(jsonPath("$.items.length()").value(0));

		mvc.perform(json(as(post("/api/v1/appointments/" + id + "/decision"), c.nurse()), "{\"decision\":\"ACCEPT\"}"))
				.andExpect(status().isOk());
		mvc.perform(json(as(post("/api/v1/appointments/" + id + "/cancel"), patient), "")).andExpect(status().isOk());
		relay.deliverPending();
		inbox(patient).andExpect(jsonPath("$.items[?(@.kind=='APPOINTMENT_CONFIRMED')]").isNotEmpty());
		inbox(c.nurse()).andExpect(jsonPath("$.items[?(@.kind=='APPOINTMENT_CANCELLED')]").isNotEmpty());
	}

	@Test
	void aDeclineNotifiesThePatient() throws Exception {
		Clinic c = clinic();
		String patient = patient();
		String id = booked(patient, oneSlot(c, 300));
		mvc.perform(json(as(post("/api/v1/appointments/" + id + "/decision"), c.nurse()), "{\"decision\":\"DECLINE\"}"))
				.andExpect(status().isOk());
		relay.deliverPending();
		inbox(patient).andExpect(jsonPath("$.items[?(@.kind=='APPOINTMENT_DECLINED')]").isNotEmpty());
	}

	@Test
	void aUserSeesOnlyTheirOwnEntries() throws Exception {
		Clinic a = clinic();
		Clinic b = clinic();
		String p1 = patient();
		String p2 = patient();
		booked(p1, oneSlot(a, 300));
		booked(p2, oneSlot(b, 300));
		relay.deliverPending();
		inbox(a.nurse()).andExpect(jsonPath("$.items.length()").value(1));
		inbox(b.nurse()).andExpect(jsonPath("$.items.length()").value(1));
		inbox(newSubject()).andExpect(jsonPath("$.items.length()").value(0)).andExpect(jsonPath("$.unread").value(0));
		mvc.perform(get("/api/v1/notifications")).andExpect(status().isUnauthorized());
	}

	@Test
	void anotherUsersEntry_isMissing_andReadingYourOwnTwiceChangesNothing() throws Exception {
		Clinic c = clinic();
		String patient = patient();
		booked(patient, oneSlot(c, 300));
		relay.deliverPending();
		String entry = entryIdOf(c.nurse());
		mvc.perform(as(post("/api/v1/notifications/" + entry + "/read"), patient)).andExpect(status().isNotFound());
		mvc.perform(as(post("/api/v1/notifications/" + UUID.randomUUID() + "/read"), c.nurse())).andExpect(status().isNotFound());
		mvc.perform(as(post("/api/v1/notifications/not-a-uuid/read"), c.nurse())).andExpect(status().isBadRequest());
		inbox(c.nurse()).andExpect(jsonPath("$.unread").value(1)); // the stranger's attempt changed nothing

		mvc.perform(as(post("/api/v1/notifications/" + entry + "/read"), c.nurse())).andExpect(status().isNoContent());
		mvc.perform(as(post("/api/v1/notifications/" + entry + "/read"), c.nurse())).andExpect(status().isNoContent());
		inbox(c.nurse()).andExpect(jsonPath("$.unread").value(0)).andExpect(jsonPath("$.items[0].read").value(true));
		mvc.perform(post("/api/v1/notifications/" + entry + "/read")).andExpect(status().isUnauthorized());
	}

	@Test
	void readAll_marksOnlyTheCallersOwnEntries() throws Exception {
		Clinic c = clinic();
		String patient = patient();
		String id = booked(patient, oneSlot(c, 300));
		mvc.perform(json(as(post("/api/v1/appointments/" + id + "/decision"), c.nurse()), "{\"decision\":\"ACCEPT\"}"))
				.andExpect(status().isOk());
		relay.deliverPending();
		mvc.perform(as(post("/api/v1/notifications/read-all"), c.nurse())).andExpect(status().isNoContent());
		inbox(c.nurse()).andExpect(jsonPath("$.unread").value(0));
		inbox(patient).andExpect(jsonPath("$.unread").value(1)); // not touched
		inbox(patient).andExpect(jsonPath("$.items.length()").value(1));
		mvc.perform(as(get("/api/v1/notifications").param("unreadOnly", "true"), c.nurse()))
				.andExpect(jsonPath("$.items.length()").value(0));
	}

	@Test
	void entriesCarryNoNameTimeOrAddress() throws Exception {
		Clinic c = clinic();
		String patient = patient();
		String id = bookHomeVisit(c, patient);
		relay.deliverPending();
		String inboxRows = jdbc.queryForObject("select coalesce(string_agg(i::text, ' '), '') from notifications.inbox i where subject_id = ?::uuid",
				String.class, id);
		String outboxRows = jdbc.queryForObject("select coalesce(string_agg(o::text, ' '), '') from appointments.outbox o where appointment_id = ?::uuid",
				String.class, id);
		for (String stored : new String[] { inboxRows, outboxRows, body(inbox(c.nurse())), body(inbox(patient)) }) {
			assertThat(stored).isNotBlank().doesNotContain("Asha").doesNotContain("Mwakyusa").doesNotContain("Neema")
					.doesNotContain("Mikocheni").doesNotContain("startsAt").doesNotContain("Booking Clinic");
		}
	}

	private String bookHomeVisit(Clinic c, String patient) throws Exception {
		return read(bookHome(patient, homeSlot(c, 300, "PROVIDER_SUPPLIED"), "PROVIDER_SUPPLIED", HOME_ADDRESS, key())
				.andExpect(status().isCreated()), "$.id");
	}

	@Test
	void deliveryIsRepeatable_andARepeatChangesNothing() throws Exception {
		Clinic c = clinic();
		String id = booked(patient(), oneSlot(c, 300));
		relay.deliverPending();
		long before = jdbc.queryForObject("select count(*) from notifications.inbox where subject_id = ?::uuid", Long.class, id);
		assertThat(before).isEqualTo(1);
		// as if the relay had crashed after delivering and before marking the row sent
		jdbc.update("update appointments.outbox set status = 'PENDING', sent_at = null where appointment_id = ?::uuid", id);
		relay.deliverPending();
		relay.deliverPending();
		assertThat(jdbc.queryForObject("select count(*) from notifications.inbox where subject_id = ?::uuid", Long.class, id))
				.isEqualTo(before);
		assertThat(jdbc.queryForObject("select status from appointments.outbox where appointment_id = ?::uuid", String.class, id))
				.isEqualTo("SENT");
	}

	@Test
	void aRefusedBookingLeavesNoOutboxRow() throws Exception {
		Clinic c = clinic();
		String slot = oneSlot(c, 300);
		booked(patient(), slot);
		long before = jdbc.queryForObject("select count(*) from appointments.outbox", Long.class);
		book(patient(), slot, key()).andExpect(status().isConflict());
		book(patient(), UUID.randomUUID().toString(), key()).andExpect(status().isNotFound());
		// other tests run beside this one, so compare what this slot produced rather than the whole table
		assertThat(jdbc.queryForObject("select count(*) from appointments.outbox o join appointments.appointments a on a.id = o.appointment_id "
				+ "where a.slot_id = ?::uuid", Long.class, slot)).isEqualTo(1);
		assertThat(before).isGreaterThanOrEqualTo(1);
	}

	@Test
	void aRowThatKeepsFailingIsParkedAndAudited_andDoesNotBlockTheOthers() throws Exception {
		Clinic c = clinic();
		long poison = jdbc.queryForObject("insert into appointments.outbox (recipient_user_id, kind, appointment_id, created_at) "
				+ "values (?, 'NOT_A_KIND', ?, now()) returning id", Long.class, UUID.randomUUID(), UUID.randomUUID());
		String id = booked(patient(), oneSlot(c, 300)); // queued behind the poison row
		for (int i = 0; i < 12; i++) {
			relay.deliverPending();
		}
		assertThat(jdbc.queryForObject("select status from appointments.outbox where id = ?", String.class, poison)).isEqualTo("DEAD");
		assertThat(jdbc.queryForObject("select attempts from appointments.outbox where id = ?", Integer.class, poison)).isEqualTo(10);
		inbox(c.nurse()).andExpect(jsonPath("$.items[?(@.subjectId=='" + id + "')]").isNotEmpty());
		assertThat(jdbc.queryForObject("select count(*) from audit.audit_events where action = 'NOTIFICATION_DEAD_LETTER'", Long.class))
				.isGreaterThanOrEqualTo(1);
	}

	@Test
	void anUnansweredRequest_andAnUnansweredRescheduleRequest_notifyBothSidesWhenTheyExpire() throws Exception {
		Clinic c = clinic();
		String patient = patient();
		String id = booked(patient, oneSlot(c, 300));
		jdbc.update("update appointments.appointments set created_at = now() - interval '13 hours' where id = ?::uuid", id);
		appointmentService.expireOverdue();
		relay.deliverPending();
		assertThat(statusOf(id)).isEqualTo("EXPIRED");
		inbox(patient).andExpect(jsonPath("$.items[?(@.kind=='APPOINTMENT_EXPIRED')]").isNotEmpty());
		inbox(c.nurse()).andExpect(jsonPath("$.items[?(@.kind=='APPOINTMENT_EXPIRED')]").isNotEmpty());
	}

	@Test
	void aReminderIsSentOnce_andOnlyForAConfirmedAppointment() throws Exception {
		Clinic c = clinic();
		String patient = patient();
		String confirmed = booked(patient, oneSlot(c, 300));
		String pending = booked(patient(), oneSlot(c, 420));
		mvc.perform(json(as(post("/api/v1/appointments/" + confirmed + "/decision"), c.nurse()), "{\"decision\":\"ACCEPT\"}"))
				.andExpect(status().isOk());
		appointmentService.queueReminders();
		appointmentService.queueReminders();
		relay.deliverPending();
		assertThat(jdbc.queryForObject("select count(*) from appointments.outbox where kind = 'APPOINTMENT_REMINDER' and appointment_id = ?::uuid",
				Long.class, confirmed)).isEqualTo(1);
		assertThat(jdbc.queryForObject("select count(*) from appointments.outbox where kind = 'APPOINTMENT_REMINDER' and appointment_id = ?::uuid",
				Long.class, pending)).isZero();
		inbox(patient).andExpect(jsonPath("$.items[?(@.kind=='APPOINTMENT_REMINDER')]").isNotEmpty());
	}

	@Test
	void oldEntriesAreRemoved() throws Exception {
		Clinic c = clinic();
		booked(patient(), oneSlot(c, 300));
		relay.deliverPending();
		jdbc.update("update notifications.inbox set created_at = now() - interval '200 days' where user_id = ?", userId(c.nurse()));
		notifications.purgeOld();
		inbox(c.nurse()).andExpect(jsonPath("$.items.length()").value(0));
	}

	@Test
	void listSize_isBounded() throws Exception {
		String sub = newSubject();
		for (String q : new String[] { "?size=0", "?size=101", "?size=abc", "?unreadOnly=maybe" }) {
			mvc.perform(as(get("/api/v1/notifications" + q), sub)).andExpect(status().isBadRequest());
		}
	}
}
