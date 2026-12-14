package tz.healthcare.shared.security;

import java.io.IOException;
import java.util.function.Consumer;

import org.slf4j.Logger;
import org.slf4j.LoggerFactory;
import org.springframework.http.MediaType;
import org.springframework.security.access.AccessDeniedException;
import org.springframework.security.web.access.AccessDeniedHandler;

import jakarta.servlet.http.HttpServletRequest;
import jakarta.servlet.http.HttpServletResponse;
import tz.healthcare.shared.audit.AuditRecorder;

/**
 * Every refused request is a security event (HCP-ARCH-003 figure 10 and section 31.10: repeated denials can signal
 * probing). Records who was refused and where, then answers with a generic 403 that reveals nothing about the
 * resource. A failing audit store never turns a refusal into an error or an allow.
 */
public final class AuditingAccessDeniedHandler implements AccessDeniedHandler {

	private static final Logger log = LoggerFactory.getLogger(AuditingAccessDeniedHandler.class);

	private final AuditRecorder audit;
	private final Consumer<HttpServletRequest> routeResolver;

	public AuditingAccessDeniedHandler(AuditRecorder audit) {
		this(audit, request -> {
		});
	}

	/**
	 * @param routeResolver finds the route pattern of a request refused before it reached a controller (a URL-level
	 *     rule in the filter chain), so the audit entry still names the route and never the raw URL
	 */
	public AuditingAccessDeniedHandler(AuditRecorder audit, Consumer<HttpServletRequest> routeResolver) {
		this.audit = audit;
		this.routeResolver = routeResolver;
	}

	@Override
	public void handle(HttpServletRequest request, HttpServletResponse response, AccessDeniedException ex)
			throws IOException {
		try {
			routeResolver.accept(request);
			audit.record(DeniedRequestAudit.entry(request));
		}
		catch (RuntimeException auditFailure) {
			log.error("Could not record an access denial", auditFailure);
		}
		response.setStatus(HttpServletResponse.SC_FORBIDDEN);
		response.setContentType(MediaType.APPLICATION_PROBLEM_JSON_VALUE);
		response.getWriter().write("{\"title\":\"Forbidden\",\"status\":403,\"detail\":\"Access is denied.\"}");
	}
}
