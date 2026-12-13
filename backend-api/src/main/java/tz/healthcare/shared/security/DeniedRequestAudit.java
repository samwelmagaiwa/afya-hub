package tz.healthcare.shared.security;

import java.util.Map;
import java.util.UUID;

import org.springframework.security.core.Authentication;
import org.springframework.security.core.context.SecurityContextHolder;
import org.springframework.web.servlet.HandlerMapping;

import jakarta.servlet.http.HttpServletRequest;
import tz.healthcare.shared.audit.AuditEntry;
import tz.healthcare.shared.audit.AuditOutcome;

/**
 * The audit entry for a refused request. It keeps to the minimum: who was refused, the HTTP method, and the route
 * <em>pattern</em> (for example {@code /api/v1/facilities/{facilityId}}), never the raw URL, so no identifiers,
 * query values or other request data reach the audit trail.
 */
public final class DeniedRequestAudit {

	private DeniedRequestAudit() {
	}

	public static AuditEntry entry(HttpServletRequest request) {
		Authentication auth = SecurityContextHolder.getContext().getAuthentication();
		UUID actor = auth instanceof ActorAuthenticationToken token ? token.actor().userId() : null;
		Object pattern = request.getAttribute(HandlerMapping.BEST_MATCHING_PATTERN_ATTRIBUTE);
		Map<String, String> details = pattern instanceof String route ? Map.of("route", route) : Map.of();
		return AuditEntry.of("ACCESS_DENIED", AuditOutcome.DENIED, actor, "http", request.getMethod(), details);
	}
}
