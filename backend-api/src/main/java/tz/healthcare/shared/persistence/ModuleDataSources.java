package tz.healthcare.shared.persistence;

import java.util.Map;
import java.util.concurrent.ConcurrentHashMap;

import javax.sql.DataSource;

import org.springframework.boot.jdbc.autoconfigure.JdbcConnectionDetails;

import com.zaxxer.hikari.HikariConfig;
import com.zaxxer.hikari.HikariDataSource;

import jakarta.annotation.PreDestroy;
import tz.healthcare.shared.persistence.ModuleDatabaseProperties.Credentials;

/**
 * Builds one small connection pool per module, each with that module's own database role. The pools are not
 * registered as {@link DataSource} beans on purpose, so the default application connection stays the only
 * {@code DataSource} bean and Spring Boot's health check and Flyway behave as before.
 */
public final class ModuleDataSources {

	private final JdbcConnectionDetails base;
	private final ModuleDatabaseProperties properties;
	private final Map<String, HikariDataSource> pools = new ConcurrentHashMap<>();

	public ModuleDataSources(JdbcConnectionDetails base, ModuleDatabaseProperties properties) {
		this.base = base;
		this.properties = properties;
	}

	public DataSource forModule(String schema) {
		return pools.computeIfAbsent(schema, this::create);
	}

	private HikariDataSource create(String schema) {
		Credentials own = properties.modules() == null ? null : properties.modules().get(schema);
		String user;
		String password;
		if (own != null && notBlank(own.username()) && notBlank(own.password())) {
			user = own.username();
			password = own.password();
		}
		else if (properties.allowSharedCredentials()) {
			user = base.getUsername();
			password = base.getPassword();
		}
		else {
			throw new IllegalStateException("No database credentials configured for module '" + schema
					+ "' (afya.database.modules." + schema + "). Refusing to share another role's credentials.");
		}
		HikariConfig config = new HikariConfig();
		config.setJdbcUrl(base.getJdbcUrl());
		config.setUsername(user);
		config.setPassword(password);
		config.setMaximumPoolSize(properties.poolSizeOrDefault());
		config.setPoolName(schema + "-pool");
		config.setInitializationFailTimeout(-1);
		return new HikariDataSource(config);
	}

	private static boolean notBlank(String value) {
		return value != null && !value.isBlank();
	}

	@PreDestroy
	void close() {
		pools.values().forEach(HikariDataSource::close);
	}
}
