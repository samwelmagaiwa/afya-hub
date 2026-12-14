package tz.healthcare.modules.appointment.application.service;

import org.slf4j.Logger;
import org.slf4j.LoggerFactory;
import org.springframework.scheduling.annotation.EnableScheduling;
import org.springframework.scheduling.annotation.Scheduled;
import org.springframework.stereotype.Component;

/**
 * The timers of the appointment module: release unanswered requests (threat model S9), queue reminders, and deliver the
 * outbox. A failing run never stops a timer and never reaches a caller; the next run tries again.
 */
@Component
@EnableScheduling
class AppointmentExpiryJob {

	private static final Logger log = LoggerFactory.getLogger(AppointmentExpiryJob.class);

	private final AppointmentService appointments;
	private final OutboxRelay relay;

	AppointmentExpiryJob(AppointmentService appointments, OutboxRelay relay) {
		this.appointments = appointments;
		this.relay = relay;
	}

	@Scheduled(fixedDelayString = "PT${afya.appointments.expiry-sweep-seconds:60}S", initialDelayString = "PT30S")
	void sweep() {
		try {
			appointments.expireOverdue();
			appointments.queueReminders();
			relay.purgeDelivered();
		}
		catch (RuntimeException ex) {
			log.error("Appointment sweep failed", ex);
		}
	}

	@Scheduled(fixedDelayString = "PT${afya.appointments.outbox-sweep-seconds:5}S", initialDelayString = "PT10S")
	void deliver() {
		try {
			relay.deliverPending();
		}
		catch (RuntimeException ex) {
			log.error("Notification delivery failed", ex);
		}
	}
}
