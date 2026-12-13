package tz.healthcare.shared.web;

import java.io.IOException;
import java.util.Map;

import org.slf4j.Logger;
import org.slf4j.LoggerFactory;
import org.springframework.http.MediaType;
import org.springframework.security.core.Authentication;
import org.springframework.security.core.context.SecurityContextHolder;
import org.springframework.web.filter.OncePerRequestFilter;

import jakarta.servlet.FilterChain;
import jakarta.servlet.ServletException;
import jakarta.servlet.http.HttpServletRequest;
import jakarta.servlet.http.HttpServletResponse;
import tz.healthcare.shared.security.ActorAuthenticationToken;
import tz.healthcare.shared.web.RateLimiter.RateLimiterUnavailableException;

/**
 * Per-caller request limit (HCP-ARCH-003 section 31.4): by user once authenticated, by network address otherwise.
 * Sensitive write endpoints have stricter limits. If the counter store is down the API fails closed (503) except
 * for the emergency guidance route, which must stay reachable (HCP-CLIN-002 section 9). Registered inside the
 * security filter chain, not as a servlet filter, so it runs after authentication.
 */
public final class RateLimitFilter extends OncePerRequestFilter {

	private static final Logger log = LoggerFactory.getLogger(RateLimitFilter.class);
	static final String EMERGENCY_PREFIX = "/api/v1/public/emergency";

	private final RateLimiter limiter;
	private final RateLimitProperties properties;

	public RateLimitFilter(RateLimiter limiter, RateLimitProperties properties) {
		this.limiter = limiter;
		this.properties = properties;
	}

	@Override
	protected boolean shouldNotFilter(HttpServletRequest request) {
		return !properties.enabled() || !request.getRequestURI().startsWith("/api/");
	}

	@Override
	protected void doFilterInternal(HttpServletRequest request, HttpServletResponse response, FilterChain chain)
			throws ServletException, IOException {
		Authentication auth = SecurityContextHolder.getContext().getAuthentication();
		boolean authenticated = auth instanceof ActorAuthenticationToken;
		String key = authenticated ? "u:" + auth.getName() : "ip:" + request.getRemoteAddr();
		String path = request.getRequestURI();

		String bucket = "default";
		int limit = authenticated ? properties.requestsPerMinute() : properties.anonymousRequestsPerMinute();
		for (Map.Entry<String, Integer> strict : properties.strictPaths().entrySet()) {
			if (path.startsWith(strict.getKey()) && !"GET".equals(request.getMethod())) {
				bucket = strict.getKey();
				limit = strict.getValue();
				break;
			}
		}

		if ("GET".equals(request.getMethod())) {
			for (Map.Entry<String, Integer> strict : properties.strictReadPaths().entrySet()) {
				if (path.startsWith(strict.getKey())) {
					bucket = strict.getKey();
					limit = strict.getValue();
					break;
				}
			}
		}

		boolean allowed;
		try {
			allowed = limiter.tryAcquire(bucket, key, limit);
		}
		catch (RateLimiterUnavailableException ex) {
			if (path.startsWith(EMERGENCY_PREFIX)) {
				chain.doFilter(request, response);
				return;
			}
			log.error("Rate limiter unavailable; failing closed", ex);
			reject(response, 503, "Service unavailable", "The service is temporarily unavailable.");
			return;
		}
		if (!allowed) {
			response.setHeader("Retry-After", "60");
			reject(response, 429, "Too many requests", "Too many requests. Try again later.");
			return;
		}
		chain.doFilter(request, response);
	}

	private static void reject(HttpServletResponse response, int status, String title, String detail)
			throws IOException {
		response.setStatus(status);
		response.setContentType(MediaType.APPLICATION_PROBLEM_JSON_VALUE);
		response.getWriter().write("{\"title\":\"" + title + "\",\"status\":" + status + ",\"detail\":\"" + detail
				+ "\"}");
	}
}
