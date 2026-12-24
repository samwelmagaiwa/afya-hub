package tz.healthcare.modules.identity.application.service;

import org.slf4j.Logger;
import org.slf4j.LoggerFactory;
import org.springframework.scheduling.annotation.Scheduled;
import org.springframework.stereotype.Component;

/** Removes sign-in challenges and sandbox messages after a day (threat model O5). A failing run never reaches a caller. */
@Component
class OtpHousekeepingJob {

	private static final Logger log = LoggerFactory.getLogger(OtpHousekeepingJob.class);

	private final OtpLoginService service;

	OtpHousekeepingJob(OtpLoginService service) {
		this.service = service;
	}

	@Scheduled(fixedDelayString = "PT1H", initialDelayString = "PT10M")
	void run() {
		try {
			service.removeOld();
		}
		catch (RuntimeException ex) {
			log.error("Sign-in code cleanup failed", ex);
		}
	}
}
