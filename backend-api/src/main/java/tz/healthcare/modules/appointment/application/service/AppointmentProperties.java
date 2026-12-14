package tz.healthcare.modules.appointment.application.service;

import org.springframework.boot.context.properties.ConfigurationProperties;
import org.springframework.boot.context.properties.bind.DefaultValue;

/** Limits that keep one account from filling a calendar or hoarding slots (threat model D1, D6, D7). */
@ConfigurationProperties(prefix = "afya.appointments")
public record AppointmentProperties(@DefaultValue("60") int maxSlotsPerRequest,
		@DefaultValue("300") int maxOpenSlotsPerProvider, @DefaultValue("5") int maxLivePerPatient,
		@DefaultValue("30") int minLeadMinutes, @DefaultValue("60") int horizonDays,
		@DefaultValue("12") int providerResponseHours, @DefaultValue("60") int expirySweepSeconds) {

	public AppointmentProperties {
		if (maxSlotsPerRequest < 1 || maxSlotsPerRequest > 200 || maxOpenSlotsPerProvider < 1
				|| maxLivePerPatient < 1 || minLeadMinutes < 0 || horizonDays < 1 || horizonDays > 365
				|| providerResponseHours < 1 || expirySweepSeconds < 5) {
			throw new IllegalArgumentException("afya.appointments settings are out of range");
		}
	}
}
