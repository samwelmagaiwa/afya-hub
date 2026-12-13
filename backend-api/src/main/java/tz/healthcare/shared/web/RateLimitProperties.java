package tz.healthcare.shared.web;

import java.util.Map;

import org.springframework.boot.context.properties.ConfigurationProperties;
import org.springframework.boot.context.properties.bind.DefaultValue;

/**
 * Request limits per minute. {@code strictPaths} maps a path prefix to a lower limit for non-GET requests on
 * sensitive endpoints (registrations, lookups, decisions).
 */
@ConfigurationProperties("afya.rate-limit")
public record RateLimitProperties(@DefaultValue("true") boolean enabled,
		@DefaultValue("120") int requestsPerMinute, @DefaultValue("30") int anonymousRequestsPerMinute,
		Map<String, Integer> strictPaths) {

	public RateLimitProperties {
		strictPaths = strictPaths == null ? Map.of() : Map.copyOf(strictPaths);
	}
}
