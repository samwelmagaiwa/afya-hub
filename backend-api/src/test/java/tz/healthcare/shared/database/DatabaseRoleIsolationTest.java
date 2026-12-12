package tz.healthcare.shared.database;

import static org.assertj.core.api.Assertions.assertThat;

import java.nio.file.Path;
import java.sql.Connection;
import java.sql.DriverManager;
import java.sql.SQLException;
import java.sql.Statement;
import java.util.List;
import java.util.Map;
import java.util.UUID;

import org.flywaydb.core.Flyway;
import org.junit.jupiter.api.AfterAll;
import org.junit.jupiter.api.BeforeAll;
import org.junit.jupiter.api.Test;
import org.testcontainers.postgresql.PostgreSQLContainer;
import org.testcontainers.utility.DockerImageName;
import org.testcontainers.utility.MountableFile;

/**
 * Proves the database privilege model of HCP-ARCH-003 sections 22.1 and 31.6 against a real PostGIS
 * container, using the same init script that the development stack runs and the real Flyway migrations
 * (needs Docker): each module role writes only to its own schema, no module role can change the schema,
 * the application connection role has no data rights, and no role is privileged.
 */
class DatabaseRoleIsolationTest {

	private static final List<String> SCHEMAS = List.of("identity", "patients", "professionals", "facilities",
			"appointments", "encounters", "clinical", "nursing", "laboratory", "radiology", "pharmacy", "telehealth",
			"emergency", "payments", "followup", "notifications", "integrations", "audit");

	private static final Path INIT_SCRIPT = Path.of("..", "infrastructure", "postgresql", "init",
			"01-roles-and-extensions.sh").toAbsolutePath().normalize();

	private static final Map<String, String> PASSWORDS = new java.util.HashMap<>();

	private static PostgreSQLContainer postgres;

	@BeforeAll
	static void startDatabaseAndRunRealInitScriptAndMigrations() throws Exception {
		PASSWORDS.put("afya_migrator", secret());
		PASSWORDS.put("afya_app", secret());
		for (String schema : SCHEMAS) {
			PASSWORDS.put(role(schema), secret());
		}
		postgres = new PostgreSQLContainer(
				DockerImageName.parse("postgis/postgis:17-3.7").asCompatibleSubstituteFor("postgres"))
				.withEnv("AFYA_MIGRATOR_PASSWORD", PASSWORDS.get("afya_migrator"))
				.withEnv("AFYA_APP_PASSWORD", PASSWORDS.get("afya_app"))
				.withEnv("KEYCLOAK_DB_PASSWORD", secret())
				.withCopyFileToContainer(MountableFile.forHostPath(INIT_SCRIPT, 0755),
						"/docker-entrypoint-initdb.d/01-roles-and-extensions.sh");
		SCHEMAS.forEach(s -> postgres.withEnv("MODULE_DB_PASSWORD_" + s.toUpperCase(), PASSWORDS.get(role(s))));
		postgres.start();

		// The real migrations, as the migration account (the way the application runs them).
		Flyway.configure().dataSource(url(), "afya_migrator", PASSWORDS.get("afya_migrator"))
				.locations("classpath:db/migration").load().migrate();

		// A table in every module schema, created by the migration account like a real migration would.
		for (String schema : SCHEMAS) {
			execute("afya_migrator", "create table " + schema + ".probe(id uuid primary key, note text)");
		}
	}

	@AfterAll
	static void stop() {
		if (postgres != null) {
			postgres.stop();
		}
	}

	@Test
	void everyModuleRoleCanReadAndWriteItsOwnSchema() throws SQLException {
		for (String schema : SCHEMAS) {
			String id = UUID.randomUUID().toString();
			assertThat(attempt(role(schema), "insert into " + schema + ".probe values ('" + id + "', 'x')"))
					.as("insert as %s into %s", role(schema), schema).isNull();
			assertThat(attempt(role(schema), "update " + schema + ".probe set note = 'y' where id = '" + id + "'"))
					.as("update").isNull();
			assertThat(attempt(role(schema), "select count(*) from " + schema + ".probe")).as("select").isNull();
			assertThat(attempt(role(schema), "delete from " + schema + ".probe where id = '" + id + "'"))
					.as("delete").isNull();
		}
	}

	@Test
	void noModuleRoleCanReadOrWriteAnotherModulesSchema() throws SQLException {
		for (String own : SCHEMAS) {
			for (String other : SCHEMAS) {
				if (own.equals(other)) {
					continue;
				}
				assertThat(attempt(role(own), "select * from " + other + ".probe"))
						.as("%s must not read %s", role(own), other).contains("permission denied");
				assertThat(attempt(role(own),
						"insert into " + other + ".probe values ('" + UUID.randomUUID() + "', 'x')"))
						.as("%s must not write %s", role(own), other).contains("permission denied");
				assertThat(attempt(role(own), "delete from " + other + ".probe"))
						.as("%s must not delete in %s", role(own), other).contains("permission denied");
			}
		}
	}

	@Test
	void noModuleRoleCanChangeTheSchema() throws SQLException {
		for (String schema : SCHEMAS) {
			String r = role(schema);
			assertThat(attempt(r, "create table " + schema + ".evil(i int)")).as("create table").contains("permission denied");
			assertThat(attempt(r, "drop table " + schema + ".probe")).as("drop table").contains("must be owner");
			assertThat(attempt(r, "alter table " + schema + ".probe add column x int")).as("alter table").contains("must be owner");
			assertThat(attempt(r, "truncate " + schema + ".probe")).as("truncate").contains("permission denied");
			assertThat(attempt(r, "create schema evil_" + schema)).as("create schema").contains("permission denied");
			assertThat(attempt(r, "create table public.evil(i int)")).as("create in public").contains("permission denied");
			assertThat(attempt(r, "create extension if not exists hstore")).as("create extension").isNotNull();
		}
	}

	@Test
	void applicationConnectionRoleHasNoDataRights() throws SQLException {
		assertThat(attempt("afya_app", "select 1")).isNull();
		for (String schema : SCHEMAS) {
			assertThat(attempt("afya_app", "select * from " + schema + ".probe")).as(schema).contains("permission denied");
			assertThat(attempt("afya_app", "insert into " + schema + ".probe values ('" + UUID.randomUUID() + "', 'x')"))
					.as(schema).contains("permission denied");
		}
		assertThat(attempt("afya_app", "create table public.evil(i int)")).contains("permission denied");
	}

	@Test
	void migrationAccountCanChangeSchemasButIsNotSuperuser() throws SQLException {
		assertThat(attempt("afya_migrator", "alter table identity.probe add column added int")).isNull();
		assertThat(attempt("afya_migrator", "alter table identity.probe drop column added")).isNull();
		assertThat(attempt("afya_migrator", "create role escalated superuser")).contains("permission denied");
	}

	@Test
	void noRoleIsPrivilegedAndEveryRoleHasAConnectionLimit() throws SQLException {
		try (Connection c = connect("afya_migrator"); Statement s = c.createStatement()) {
			var rs = s.executeQuery("""
					select rolname, rolsuper, rolcreatedb, rolcreaterole, rolreplication, rolbypassrls, rolconnlimit
					from pg_roles where rolname like 'afya\\_%' escape '\\'""");
			int seen = 0;
			while (rs.next()) {
				seen++;
				String name = rs.getString("rolname");
				assertThat(rs.getBoolean("rolsuper")).as(name + " superuser").isFalse();
				assertThat(rs.getBoolean("rolcreatedb")).as(name + " createdb").isFalse();
				assertThat(rs.getBoolean("rolcreaterole")).as(name + " createrole").isFalse();
				assertThat(rs.getBoolean("rolreplication")).as(name + " replication").isFalse();
				assertThat(rs.getBoolean("rolbypassrls")).as(name + " bypassrls").isFalse();
				assertThat(rs.getInt("rolconnlimit")).as(name + " connection limit").isPositive();
			}
			assertThat(seen).isEqualTo(SCHEMAS.size() + 2); // modules + afya_migrator + afya_app
		}
	}

	@Test
	void anonymousAccessAndWrongPasswordsAreRejected() {
		assertThat(connectionError("afya_m_identity", "wrong-password")).contains("password authentication failed");
		assertThat(connectionError("nobody", "x")).isNotNull();
	}

	// ---- helpers ----

	private static String role(String schema) {
		return "afya_m_" + schema;
	}

	private static String secret() {
		return UUID.randomUUID().toString().replace("-", "") + UUID.randomUUID().toString().replace("-", "");
	}

	private static String url() {
		return "jdbc:postgresql://" + postgres.getHost() + ":" + postgres.getMappedPort(5432) + "/" + postgres.getDatabaseName();
	}

	private static Connection connect(String user) throws SQLException {
		return DriverManager.getConnection(url(), user, PASSWORDS.get(user));
	}

	private static void execute(String user, String sql) throws SQLException {
		try (Connection c = connect(user); Statement s = c.createStatement()) {
			s.execute(sql);
		}
	}

	/** Runs a statement as the given role; returns null on success or the database's error message. */
	private static String attempt(String user, String sql) throws SQLException {
		try (Connection c = connect(user); Statement s = c.createStatement()) {
			s.execute(sql);
			return null;
		}
		catch (SQLException e) {
			return e.getMessage();
		}
	}

	private static String connectionError(String user, String password) {
		try (Connection c = DriverManager.getConnection(url(), user, password)) {
			return null;
		}
		catch (SQLException e) {
			return e.getMessage();
		}
	}

}
