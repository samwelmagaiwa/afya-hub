package tz.healthcare.modules.identity.application.service;

import org.slf4j.Logger;
import org.slf4j.LoggerFactory;
import org.springframework.beans.factory.annotation.Value;
import org.springframework.boot.context.event.ApplicationReadyEvent;
import org.springframework.context.event.EventListener;
import org.springframework.stereotype.Component;

/**
 * On a brand-new installation there is nobody who can grant the first administrator role. If
 * {@code AFYA_BOOTSTRAP_ADMIN_SUBJECT} (the Keycloak subject of the first administrator) is set and no
 * administrator exists, that account receives the role. It does nothing once any administrator exists, so the
 * variable can safely stay set or be removed.
 */
@Component
class BootstrapAdministrator {

	private static final Logger log = LoggerFactory.getLogger(BootstrapAdministrator.class);

	private final IdentityService identity;
	private final String subject;

	BootstrapAdministrator(IdentityService identity,
			@Value("${afya.identity.bootstrap-admin-subject:}") String subject) {
		this.identity = identity;
		this.subject = subject;
	}

	@EventListener(ApplicationReadyEvent.class)
	void run() {
		if (subject.isBlank()) {
			return;
		}
		if (identity.bootstrapAdministrator(subject.trim())) {
			log.warn("Bootstrap super administrator role granted to the configured subject. Remove the bootstrap setting.");
		}
	}
}
