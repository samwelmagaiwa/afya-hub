package tz.healthcare.modules.laboratory.application.service;

import java.time.Clock;

import org.slf4j.Logger;
import org.slf4j.LoggerFactory;
import org.springframework.scheduling.annotation.Scheduled;
import org.springframework.stereotype.Component;

/** Raises overdue critical results and delivers what is waiting. */
@Component
class LaboratoryNotificationJob {

	private static final Logger log = LoggerFactory.getLogger(LaboratoryNotificationJob.class);

	private final LaboratoryService service;
	private final LaboratoryNotificationRelay relay;
	private final Clock clock = Clock.systemUTC();

	LaboratoryNotificationJob(LaboratoryService service, LaboratoryNotificationRelay relay) {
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
			log.error("Laboratory notification sweep failed", ex);
		}
	}
}
