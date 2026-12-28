package tz.healthcare.modules.telehealth.application.service;

import org.springframework.boot.context.properties.ConfigurationProperties;

/** Timing of video visits (docs/security/PHASE6D_THREAT_MODEL.md T2, T6). Provider credentials are not here. */
@ConfigurationProperties("afya.telehealth")
public record TelehealthProperties(Integer tokenMinutes, Integer earlyJoinMinutes, Integer lateJoinMinutes,
		Boolean jobsEnabled) {

	public TelehealthProperties {
		tokenMinutes = tokenMinutes == null ? 10 : tokenMinutes;
		earlyJoinMinutes = earlyJoinMinutes == null ? 15 : earlyJoinMinutes;
		lateJoinMinutes = lateJoinMinutes == null ? 30 : lateJoinMinutes;
		jobsEnabled = jobsEnabled == null || jobsEnabled;
		if (tokenMinutes < 1 || tokenMinutes > 15) {
			throw new IllegalStateException("afya.telehealth.token-minutes must be between 1 and 15");
		}
		if (earlyJoinMinutes < 0 || earlyJoinMinutes > 60 || lateJoinMinutes < 0 || lateJoinMinutes > 120) {
			throw new IllegalStateException("afya.telehealth join window is out of range");
		}
	}
}
