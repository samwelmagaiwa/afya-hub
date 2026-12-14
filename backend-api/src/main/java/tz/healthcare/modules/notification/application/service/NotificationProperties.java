package tz.healthcare.modules.notification.application.service;

import org.springframework.boot.context.properties.ConfigurationProperties;
import org.springframework.boot.context.properties.bind.DefaultValue;

/** How long an inbox entry is kept (HCP-CLIN-002 retention rules decide the final figure). */
@ConfigurationProperties(prefix = "afya.notifications")
public record NotificationProperties(@DefaultValue("90") int retentionDays) {

	public NotificationProperties {
		if (retentionDays < 1 || retentionDays > 3650) {
			throw new IllegalArgumentException("afya.notifications.retention-days is out of range");
		}
	}
}
