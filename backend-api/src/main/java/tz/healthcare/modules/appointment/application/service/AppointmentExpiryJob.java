package tz.healthcare.modules.appointment.application.service;

import org.springframework.scheduling.annotation.EnableScheduling;
import org.springframework.scheduling.annotation.Scheduled;
import org.springframework.stereotype.Component;

/** Releases slots held by requests no provider answered (threat model S9). */
@Component
@EnableScheduling
class AppointmentExpiryJob {

	private final AppointmentService appointments;

	AppointmentExpiryJob(AppointmentService appointments) {
		this.appointments = appointments;
	}

	@Scheduled(fixedDelayString = "PT${afya.appointments.expiry-sweep-seconds:60}S", initialDelayString = "PT30S")
	void sweep() {
		try {
			appointments.expireOverdue();
		}
		catch (RuntimeException ex) {
			// Next sweep tries again; a failing sweep must never stop the timer or reach a caller.
			org.slf4j.LoggerFactory.getLogger(AppointmentExpiryJob.class).error("Appointment expiry sweep failed", ex);
		}
	}
}
