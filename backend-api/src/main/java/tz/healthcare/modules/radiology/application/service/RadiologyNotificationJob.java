package tz.healthcare.modules.radiology.application.service;

import java.time.Clock;

import org.slf4j.Logger;
import org.slf4j.LoggerFactory;
import org.springframework.scheduling.annotation.Scheduled;
import org.springframework.stereotype.Component;

/** Raises overdue critical results and delivers what is waiting. */
@Component
class RadiologyNotificationJob {

	private static final Logger log = LoggerFactory.getLogger(RadiologyNotificationJob.class);

	private final RadiologyService service;
	private final RadiologyNotificationRelay relay;
	private final Clock clock = Clock.systemUTC();

	RadiologyNotificationJob(RadiologyService service, RadiologyNotificationRelay relay) {
		this.service = service;
		this.relay = relay;
	}

	@Scheduled(fixedDelayString = "PT${afya.results.sweep-seconds:15}S", initialDelayString = "PT40S")
	void sweep() {
		try {
			service.escalateOverdue(clock.instant());
			relay.deliverPending();
			relay.purgeDelivered();
		}
		catch (RuntimeException ex) {
			log.error("Radiology notification sweep failed", ex);
		}
	}
}
