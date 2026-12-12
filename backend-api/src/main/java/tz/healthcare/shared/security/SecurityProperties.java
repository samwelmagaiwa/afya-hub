package tz.healthcare.shared.security;

import java.util.List;

import org.springframework.boot.context.properties.ConfigurationProperties;

/**
 * Security settings bound from {@code afya.security.*}.
 *
 * @param cors cross-origin settings
 */
@ConfigurationProperties(prefix = "afya.security")
public record SecurityProperties(Cors cors) {

	public SecurityProperties {
		cors = cors == null ? new Cors(List.of()) : cors;
	}

	/**
	 * @param allowedOrigins exact origins allowed to call the API from a browser; never a wildcard
	 */
	public record Cors(List<String> allowedOrigins) {

		public Cors {
			allowedOrigins = allowedOrigins == null ? List.of() : List.copyOf(allowedOrigins);
			if (allowedOrigins.stream().anyMatch(o -> o.contains("*"))) {
				throw new IllegalArgumentException("Wildcard CORS origins are not allowed");
			}
		}
	}
}
