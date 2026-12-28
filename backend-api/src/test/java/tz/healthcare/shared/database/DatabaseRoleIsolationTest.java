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
	void auditTrail_cannotBeChangedByItsOwnModuleRole() throws SQLException {
		String r = "afya_m_audit";
		String id = UUID.randomUUID().toString();
		String zeros = "0".repeat(64);
		assertThat(attempt(r, "insert into audit.audit_events (id, occurred_at, action, outcome, prev_hash, hash) values ('"
				+ id + "', now(), 'TEST_EVENT', 'SUCCESS', '" + zeros + "', '" + "a".repeat(64) + "')")).isNull();
		assertThat(attempt(r, "select count(*) from audit.audit_events")).isNull();
		assertThat(attempt(r, "update audit.audit_events set action = 'FORGED'")).contains("permission denied");
		assertThat(attempt(r, "delete from audit.audit_events")).contains("permission denied");
		assertThat(attempt(r, "truncate audit.audit_events")).contains("permission denied");
		// Even the table owner is stopped by the trigger.
		assertThat(attempt("afya_migrator", "update audit.audit_events set action = 'FORGED'")).contains("append-only");
	}

	@Test
	void roleCatalogue_isReadOnlyForTheIdentityModuleRole() throws SQLException {
		String r = "afya_m_identity";
		assertThat(attempt(r, "select count(*) from identity.roles")).isNull();
		assertThat(attempt(r, "insert into identity.roles values ('GOD', 'God')")).contains("permission denied");
		assertThat(attempt(r, "update identity.roles set name = 'x'")).contains("permission denied");
		assertThat(attempt(r, "delete from identity.roles")).contains("permission denied");
		assertThat(attempt(r, "select count(*) from identity.users")).isNull();
	}

	@Test
	void verificationHistory_isAppendOnlyForTheProfessionalsModuleRole() throws SQLException {
		String r = "afya_m_professionals";
		assertThat(attempt(r, "select count(*) from professionals.professional_verification_events")).isNull();
		assertThat(attempt(r, "update professionals.professional_verification_events set reason = 'x'"))
				.contains("permission denied");
		assertThat(attempt(r, "delete from professionals.professional_verification_events")).contains("permission denied");
		assertThat(attempt(r, "select count(*) from professionals.professional_profiles")).isNull();
		assertThat(attempt(r, "update professionals.professional_profiles set display_name = display_name")).isNull();
	}

	@Test
	void consentAndFacilityChangeHistory_areAppendOnlyForTheirModuleRoles() throws SQLException {
		String patients = "afya_m_patients";
		assertThat(attempt(patients, "select count(*) from patients.consent_records")).isNull();
		assertThat(attempt(patients, "update patients.consent_records set status = 'GRANTED'")).contains("permission denied");
		assertThat(attempt(patients, "delete from patients.consent_records")).contains("permission denied");
		assertThat(attempt(patients, "truncate patients.consent_records")).contains("permission denied");
		assertThat(attempt(patients, "select count(*) from patients.dependants")).isNull();
		assertThat(attempt(patients, "select count(*) from facilities.facility_change_events")).contains("permission denied");

		String facilities = "afya_m_facilities";
		assertThat(attempt(facilities, "select count(*) from facilities.facility_change_events")).isNull();
		assertThat(attempt(facilities, "update facilities.facility_change_events set new_value = 'x'")).contains("permission denied");
		assertThat(attempt(facilities, "delete from facilities.facility_change_events")).contains("permission denied");
		assertThat(attempt(facilities, "select count(*) from patients.dependants")).contains("permission denied");
		// idempotency keys of one module are out of reach of the other
		assertThat(attempt(facilities, "select count(*) from patients.idempotency_keys")).contains("permission denied");
		assertThat(attempt(patients, "select count(*) from facilities.idempotency_keys")).contains("permission denied");
	}

	@Test
	void facilityModuleRole_canWriteSpatialData_withoutOwningAnything() throws SQLException {
		String r = "afya_m_facilities";
		assertThat(attempt(r, "insert into facilities.healthcare_facilities (id, legal_name, facility_type, jurisdiction, "
				+ "address_text, location, status, created_by, submitted_at) values ('" + UUID.randomUUID()
				+ "', 'Test Clinic', 'CLINIC', 'TZ-MAINLAND', 'Plot 1, Dar es Salaam', "
				+ "CAST(ST_SetSRID(ST_MakePoint(39.21, -6.79), 4326) AS geography), 'SUBMITTED', '" + UUID.randomUUID()
				+ "', now())")).isNull();
		assertThat(attempt(r, "select ST_Y(CAST(location AS geometry)) from facilities.healthcare_facilities")).isNull();
		assertThat(attempt(r, "select count(*) from patients.patient_profiles")).contains("permission denied");
	}

	@Test
	void paymentsModuleRole_cannotChangeTheBooksOrReadOtherModules() throws SQLException {
		String r = "afya_m_payments";
		assertThat(attempt(r, "select count(*) from payments.ledger_entries")).isNull();
		assertThat(attempt(r, "update payments.ledger_entries set debit = debit")).contains("permission denied");
		assertThat(attempt(r, "delete from payments.ledger_entries")).contains("permission denied");
		assertThat(attempt(r, "truncate payments.ledger_entries")).contains("permission denied");
		assertThat(attempt(r, "update payments.payment_status_history set reason = 'X'")).contains("permission denied");
		assertThat(attempt(r, "delete from payments.payment_intents")).contains("permission denied");
		assertThat(attempt(r, "delete from payments.webhook_events")).contains("permission denied");
		// Phase 5B: refunds, disputes, statements and exceptions are never deleted or rewritten
		assertThat(attempt(r, "delete from payments.refunds")).contains("permission denied");
		assertThat(attempt(r, "truncate payments.refunds")).contains("permission denied");
		assertThat(attempt(r, "delete from payments.disputes")).contains("permission denied");
		assertThat(attempt(r, "delete from payments.reconciliation_exceptions")).contains("permission denied");
		assertThat(attempt(r, "update payments.refund_status_history set reason = 'X'")).contains("permission denied");
		assertThat(attempt(r, "delete from payments.refund_status_history")).contains("permission denied");
		assertThat(attempt(r, "update payments.provider_statements set line_count = 0")).contains("permission denied");
		assertThat(attempt(r, "delete from payments.statement_lines")).contains("permission denied");
		assertThat(attempt(r, "select count(*) from payments.refunds")).isNull();
		// Phase 5C: payouts and their history are never deleted or rewritten behind the application's back
		assertThat(attempt(r, "delete from payments.payouts")).contains("permission denied");
		assertThat(attempt(r, "truncate payments.payouts")).contains("permission denied");
		assertThat(attempt(r, "delete from payments.payout_accounts")).contains("permission denied");
		assertThat(attempt(r, "truncate payments.payout_accounts")).contains("permission denied");
		assertThat(attempt(r, "update payments.payout_status_history set reason = 'X'")).contains("permission denied");
		assertThat(attempt(r, "delete from payments.payout_status_history")).contains("permission denied");
		assertThat(attempt(r, "select count(*) from payments.payouts")).isNull();
		assertThat(attempt("afya_m_appointments", "select count(*) from payments.payouts")).contains("permission denied");
		assertThat(attempt("afya_m_appointments", "select count(*) from payments.payout_accounts")).contains("permission denied");
		assertThat(attempt(r, "select count(*) from appointments.appointments")).contains("permission denied");
		assertThat(attempt(r, "select count(*) from patients.patient_identity")).contains("permission denied");
		assertThat(attempt(r, "select count(*) from identity.users")).contains("permission denied");
		assertThat(attempt("afya_m_appointments", "select count(*) from payments.payment_intents")).contains("permission denied");
	}

	@Test
	void followUpModuleRole_cannotRewriteOrDeleteHistoryOrReadOtherModules() throws SQLException {
		String r = "afya_m_followup";
		for (String table : List.of("care_episodes", "care_episode_closures", "follow_ups", "follow_up_cancellations",
				"follow_up_responses", "follow_up_reviews")) {
			assertThat(attempt(r, "select count(*) from followup." + table)).isNull();
			assertThat(attempt(r, "delete from followup." + table)).contains("permission denied");
			assertThat(attempt(r, "truncate followup." + table)).contains("permission denied");
		}
		assertThat(attempt(r, "update followup.follow_up_responses set red_flag = false")).contains("permission denied");
		assertThat(attempt(r, "update followup.follow_ups set due_at = now()")).contains("permission denied");
		assertThat(attempt(r, "select count(*) from encounters.encounters")).contains("permission denied");
		assertThat(attempt(r, "select count(*) from patients.patient_identity")).contains("permission denied");
		assertThat(attempt(r, "select count(*) from audit.audit_events")).contains("permission denied");
		assertThat(attempt("afya_m_encounters", "select count(*) from followup.follow_ups")).contains("permission denied");
		assertThat(attempt("afya_m_patients", "select count(*) from followup.follow_up_responses")).contains("permission denied");
	}

	@Test
	void telehealthModuleRole_cannotRewriteHistoryOrDeleteSessions() throws SQLException {
		String r = "afya_m_telehealth";
		for (String table : List.of("sessions", "session_events", "revocations")) {
			assertThat(attempt(r, "select count(*) from telehealth." + table)).isNull();
			assertThat(attempt(r, "delete from telehealth." + table)).contains("permission denied");
			assertThat(attempt(r, "truncate telehealth." + table)).contains("permission denied");
		}
		assertThat(attempt(r, "update telehealth.session_events set code = 'x'")).contains("permission denied");
		assertThat(attempt(r, "select count(*) from appointments.appointments")).contains("permission denied");
		assertThat(attempt("afya_m_appointments", "select count(*) from telehealth.sessions")).contains("permission denied");
	}

	@Test
	void radiologyModuleRole_cannotRewriteReportsOrBeReadByOthers() throws SQLException {
		String r = "afya_m_radiology";
		for (String table : List.of("examinations", "examination_events", "orders", "cancellations", "schedules",
				"performances", "reports", "acknowledgements")) {
			assertThat(attempt(r, "select count(*) from radiology." + table)).isNull();
			assertThat(attempt(r, "delete from radiology." + table)).contains("permission denied");
			assertThat(attempt(r, "truncate radiology." + table)).contains("permission denied");
		}
		assertThat(attempt(r, "update radiology.reports set content_enc = 'x'")).contains("permission denied");
		assertThat(attempt(r, "select count(*) from laboratory.results")).contains("permission denied");
		assertThat(attempt("afya_m_laboratory", "select count(*) from radiology.reports")).contains("permission denied");
	}

	@Test
	void laboratoryModuleRole_cannotRewriteResultsOrBeReadByOthers() throws SQLException {
		String r = "afya_m_laboratory";
		for (String table : List.of("tests", "test_events", "orders", "order_tests", "order_cancellations", "specimens",
				"specimen_decisions", "results", "authorisations", "acknowledgements")) {
			assertThat(attempt(r, "select count(*) from laboratory." + table)).isNull();
			assertThat(attempt(r, "delete from laboratory." + table)).contains("permission denied");
			assertThat(attempt(r, "truncate laboratory." + table)).contains("permission denied");
		}
		assertThat(attempt(r, "update laboratory.results set values_enc = 'x'")).contains("permission denied");
		assertThat(attempt(r, "select count(*) from clinical.prescriptions")).contains("permission denied");
		assertThat(attempt("afya_m_clinical", "select count(*) from laboratory.results")).contains("permission denied");
	}

	@Test
	void pharmacyModuleRole_cannotRewriteTheCatalogueRecallsOrStockHistory() throws SQLException {
		String r = "afya_m_pharmacy";
		for (String table : List.of("medicines", "medicine_events", "medicine_recalls", "stock_changes")) {
			assertThat(attempt(r, "select count(*) from pharmacy." + table)).isNull();
			assertThat(attempt(r, "delete from pharmacy." + table)).contains("permission denied");
			assertThat(attempt(r, "truncate pharmacy." + table)).contains("permission denied");
		}
		assertThat(attempt(r, "update pharmacy.medicines set controlled = false")).contains("permission denied");
		for (String table : List.of("orders", "order_lines", "order_events", "order_quotes", "order_codes",
				"order_code_failures", "reservations")) {
			assertThat(attempt(r, "select count(*) from pharmacy." + table)).isNull();
			assertThat(attempt(r, "delete from pharmacy." + table)).contains("permission denied");
		}
		assertThat(attempt(r, "delete from pharmacy.stock")).contains("permission denied");
		assertThat(attempt("afya_m_clinical", "select count(*) from pharmacy.stock")).contains("permission denied");
	}

	@Test
	void pharmacyModuleRole_cannotRewriteOrDeleteHistoryOrReadOtherModules() throws SQLException {
		String r = "afya_m_pharmacy";
		for (String table : List.of("prescription_shares", "share_closures", "dispensings")) {
			assertThat(attempt(r, "select count(*) from pharmacy." + table)).isNull();
			assertThat(attempt(r, "delete from pharmacy." + table)).contains("permission denied");
			assertThat(attempt(r, "truncate pharmacy." + table)).contains("permission denied");
		}
		assertThat(attempt(r, "update pharmacy.dispensings set counselled = true")).contains("permission denied");
		assertThat(attempt(r, "update pharmacy.prescription_shares set expires_at = now()")).contains("permission denied");
		assertThat(attempt(r, "select count(*) from clinical.prescriptions")).contains("permission denied");
		assertThat(attempt(r, "select count(*) from patients.patient_identity")).contains("permission denied");
		assertThat(attempt(r, "select count(*) from audit.audit_events")).contains("permission denied");
		assertThat(attempt("afya_m_clinical", "select count(*) from pharmacy.dispensings")).contains("permission denied");
	}

	@Test
	void identityModuleRole_canRunPhoneSignIn_butCannotWipeItOrBeReadByOthers() throws SQLException {
		String r = role("identity");
		assertThat(attempt(r, """
				insert into identity.otp_challenges (id, phone_index, phone_enc, device_index, source_index, code_hash, created_at, expires_at)
				values (gen_random_uuid(), 'p', 'e', 'd', 's', 'h', now(), now() + interval '5 minutes')""")).isNull();
		assertThat(attempt(r, "update identity.otp_challenges set state = 'USED'")).isNull();
		assertThat(attempt(r, "insert into identity.sandbox_sms (phone_mask, body, created_at) values ('m', 'b', now())")).isNull();
		assertThat(attempt(r, "delete from identity.otp_challenges")).isNull(); // the daily clean-up
		assertThat(attempt(r, "truncate identity.otp_challenges")).contains("permission denied");
		assertThat(attempt(r, "truncate identity.sandbox_sms")).contains("permission denied");
		assertThat(attempt("afya_m_payments", "select count(*) from identity.otp_challenges")).contains("permission denied");
		assertThat(attempt("afya_m_patients", "select count(*) from identity.sandbox_sms")).contains("permission denied");
	}

	@Test
	void patientModuleRole_cannotReadIdentityAccountsOrProfessionals() throws SQLException {
		String r = "afya_m_patients";
		assertThat(attempt(r, "select count(*) from patients.patient_identity")).isNull();
		assertThat(attempt(r, "select count(*) from identity.users")).contains("permission denied");
		assertThat(attempt(r, "select count(*) from professionals.professional_registrations")).contains("permission denied");
		assertThat(attempt(r, "select count(*) from audit.audit_events")).contains("permission denied");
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
