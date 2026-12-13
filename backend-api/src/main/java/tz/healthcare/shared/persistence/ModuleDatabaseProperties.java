package tz.healthcare.shared.persistence;

import java.util.Map;

import org.springframework.boot.context.properties.ConfigurationProperties;

/**
 * Credentials of the per-module database roles (HCP-ARCH-003 sections 22.1 and 31.6). Each module connects only
 * with its own role. {@code allowSharedCredentials} lets automated tests and a throwaway local database use the
 * default connection for every module; it must stay false everywhere else, and then every module needs its own
 * credentials or the application refuses to start.
 */
@ConfigurationProperties("afya.database")
public record ModuleDatabaseProperties(boolean allowSharedCredentials, Integer poolSize,
		Map<String, Credentials> modules) {

	public record Credentials(String username, String password) {
	}

	public int poolSizeOrDefault() {
		return poolSize == null ? 5 : poolSize;
	}
}
