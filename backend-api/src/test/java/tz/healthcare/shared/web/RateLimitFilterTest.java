package tz.healthcare.shared.web;

import static org.assertj.core.api.Assertions.assertThat;

import java.util.Map;

import org.junit.jupiter.api.Test;
import org.springframework.mock.web.MockFilterChain;
import org.springframework.mock.web.MockHttpServletRequest;
import org.springframework.mock.web.MockHttpServletResponse;

/** Threat model PHASE1_THREAT_MODEL.md: when the counter store is down, the API fails closed, but emergency guidance stays reachable. */
class RateLimitFilterTest {

	private static final RateLimiter DOWN = (bucket, key, limit) -> {
		throw new RateLimiter.RateLimiterUnavailableException(new RuntimeException("redis down"));
	};

	private static MockHttpServletResponse call(RateLimiter limiter, String path) throws Exception {
		RateLimitFilter filter = new RateLimitFilter(limiter, new RateLimitProperties(true, 120, 30, Map.of(), Map.of()));
		MockHttpServletRequest request = new MockHttpServletRequest("GET", path);
		request.setRequestURI(path);
		MockHttpServletResponse response = new MockHttpServletResponse();
		filter.doFilter(request, response, new MockFilterChain());
		return response;
	}

	@Test
	void counterStoreDown_blocksNormalRoutes() throws Exception {
		assertThat(call(DOWN, "/api/v1/patients/me").getStatus()).isEqualTo(503);
	}

	@Test
	void counterStoreDown_stillServesEmergencyGuidance() throws Exception {
		assertThat(call(DOWN, "/api/v1/public/emergency-guidance").getStatus()).isEqualTo(200);
	}

	@Test
	void overTheLimit_is429_withRetryAfter() throws Exception {
		MockHttpServletResponse response = call((bucket, key, limit) -> false, "/api/v1/patients/me");
		assertThat(response.getStatus()).isEqualTo(429);
		assertThat(response.getHeader("Retry-After")).isNotBlank();
	}
}
