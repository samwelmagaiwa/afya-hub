package tz.healthcare;

import static org.assertj.core.api.Assertions.assertThat;

import java.util.List;

import org.junit.jupiter.api.Test;
import org.springframework.beans.factory.annotation.Autowired;
import org.springframework.boot.test.context.SpringBootTest;
import org.springframework.context.annotation.Import;
import org.springframework.jdbc.core.JdbcTemplate;
import org.springframework.test.context.ActiveProfiles;

/** Starts the whole application against real PostgreSQL/PostGIS, Redis and RabbitMQ containers (needs Docker). */
@Import(TestcontainersConfiguration.class)
@SpringBootTest
@ActiveProfiles("test")
class HealthcareApplicationTests {

	@Autowired
	JdbcTemplate jdbc;

	@Test
	void contextLoads() {
	}

	@Test
	void migrationsCreateOneSchemaPerModule() {
		List<String> schemas = jdbc.queryForList(
				"select schema_name from information_schema.schemata", String.class);
		assertThat(schemas).contains("identity", "patients", "professionals", "facilities", "appointments",
				"encounters", "clinical", "nursing", "laboratory", "radiology", "pharmacy", "telehealth",
				"emergency", "payments", "followup", "notifications", "integrations", "audit");
	}

	@Test
	void postgisIsAvailable() {
		String version = jdbc.queryForObject("select postgis_version()", String.class);
		assertThat(version).isNotBlank();
	}

}
