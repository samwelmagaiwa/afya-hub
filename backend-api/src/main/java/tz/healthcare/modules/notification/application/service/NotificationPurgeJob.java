package tz.healthcare.modules.notification.application.service;

import org.slf4j.Logger;
import org.slf4j.LoggerFactory;
import org.springframework.scheduling.annotation.Scheduled;
import org.springframework.stereotype.Component;

/** Removes inbox entries past their retention, once an hour. */
@Component
class NotificationPurgeJob {

	private static final Logger log = LoggerFactory.getLogger(NotificationPurgeJob.class);

	private final NotificationService notifications;

	NotificationPurgeJob(NotificationService notifications) {
		this.notifications = notifications;
	}

	@Scheduled(fixedDelayString = "PT1H", initialDelayString = "PT5M")
	void purge() {
		try {
			notifications.purgeOld();
		}
		catch (RuntimeException ex) {
			log.error("Notification purge failed", ex);
		}
	}
}
