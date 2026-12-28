package tz.healthcare.modules.telehealth.application.service;

import org.slf4j.Logger;
import org.slf4j.LoggerFactory;
import org.springframework.scheduling.annotation.EnableScheduling;
import org.springframework.scheduling.annotation.Scheduled;
import org.springframework.stereotype.Component;

/** The timers of video visits. A failing run never stops a timer; the next run tries again. */
@Component
@EnableScheduling
class TelehealthJob {

	private static final Logger log = LoggerFactory.getLogger(TelehealthJob.class);

	private final SessionMaintenance maintenance;
	private final TelehealthProperties properties;

	TelehealthJob(SessionMaintenance maintenance, TelehealthProperties properties) {
		this.maintenance = maintenance;
		this.properties = properties;
	}

	@Scheduled(fixedDelayString = "PT${afya.telehealth.sweep-seconds:30}S", initialDelayString = "PT20S")
	void sweep() {
		if (!properties.jobsEnabled()) {
			return;
		}
		try {
			maintenance.endSessionsThatNoLongerQualify();
		}
		catch (RuntimeException ex) {
			log.error("Video session sweep failed", ex);
		}
	}

	@Scheduled(fixedDelayString = "PT${afya.telehealth.revocation-seconds:2}S", initialDelayString = "PT15S")
	void revoke() {
		if (!properties.jobsEnabled()) {
			return;
		}
		try {
			maintenance.deliverRevocations();
		}
		catch (RuntimeException ex) {
			log.error("Video revocation failed", ex);
		}
	}
}
