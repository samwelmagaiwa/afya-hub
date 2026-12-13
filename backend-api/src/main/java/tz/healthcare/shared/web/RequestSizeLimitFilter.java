package tz.healthcare.shared.web;

import java.io.IOException;
import java.util.Set;

import org.springframework.beans.factory.annotation.Value;
import org.springframework.core.Ordered;
import org.springframework.core.annotation.Order;
import org.springframework.http.MediaType;
import org.springframework.stereotype.Component;
import org.springframework.web.filter.OncePerRequestFilter;

import jakarta.servlet.FilterChain;
import jakarta.servlet.ServletException;
import jakarta.servlet.http.HttpServletRequest;
import jakarta.servlet.http.HttpServletResponse;

/**
 * Rejects oversized API request bodies before any parsing (HCP-ARCH-003 section 31.4): 413 when the declared size
 * is above the limit, 411 when a body is sent without a declared length (chunked), so the limit cannot be
 * bypassed by streaming. File uploads will get their own, separately limited endpoints.
 */
@Component
@Order(Ordered.HIGHEST_PRECEDENCE + 10)
public class RequestSizeLimitFilter extends OncePerRequestFilter {

	private static final Set<String> BODY_METHODS = Set.of("POST", "PUT", "PATCH");

	private final long maxBodyBytes;

	public RequestSizeLimitFilter(@Value("${afya.limits.max-body-bytes:65536}") long maxBodyBytes) {
		this.maxBodyBytes = maxBodyBytes;
	}

	@Override
	protected boolean shouldNotFilter(HttpServletRequest request) {
		return !request.getRequestURI().startsWith("/api/") || !BODY_METHODS.contains(request.getMethod());
	}

	@Override
	protected void doFilterInternal(HttpServletRequest request, HttpServletResponse response, FilterChain chain)
			throws ServletException, IOException {
		String transferEncoding = request.getHeader("Transfer-Encoding");
		if (transferEncoding != null && !transferEncoding.isBlank()) {
			reject(response, 411, "Length required", "A request body must declare its length.");
			return;
		}
		if (request.getContentLengthLong() > maxBodyBytes) {
			reject(response, 413, "Payload too large", "The request body is too large.");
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
