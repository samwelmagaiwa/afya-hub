package tz.healthcare.shared;

import static org.assertj.core.api.Assertions.assertThat;

import java.util.Properties;

import org.junit.jupiter.api.Test;
import org.springframework.beans.factory.config.YamlPropertiesFactoryBean;
import org.springframework.core.io.ClassPathResource;

/** Routine INFO logging is off by default and nothing writes a log file (the audit trail is the security record). */
class LoggingConfigTest {

	private static Properties config() {
		YamlPropertiesFactoryBean yaml = new YamlPropertiesFactoryBean();
		yaml.setResources(new ClassPathResource("application.yml"));
		return yaml.getObject();
	}

	@Test
	void theDefaultLevelIsWarn_andCanOnlyBeChangedThroughOneNamedVariable() {
		assertThat(config().getProperty("logging.level.root")).isEqualTo("${LOG_LEVEL:WARN}");
	}

	@Test
	void noLogFileIsConfigured() {
		assertThat(config().stringPropertyNames()).noneMatch(k -> k.startsWith("logging.file"))
				.noneMatch(k -> k.startsWith("logging.logback"));
	}

	@Test
	void noPackageIsSetToInfoOrBelow() {
		config().stringPropertyNames().stream().filter(k -> k.startsWith("logging.level.")).forEach(
				k -> assertThat(config().getProperty(k)).as(k).doesNotContainIgnoringCase("INFO")
						.doesNotContainIgnoringCase("DEBUG").doesNotContainIgnoringCase("TRACE"));
	}

	@Test
	void addingTheLoggingSection_didNotMoveOtherSettingsOutOfPlace() {
		// A mis-indented block once pushed the settings after it under "logging", silently dropping them.
		assertThat(config().getProperty("spring.jackson.deserialization.fail-on-unknown-properties")).isEqualTo("true");
		assertThat(config().getProperty("spring.datasource.url")).isNotBlank();
		assertThat(config().stringPropertyNames()).noneMatch(k -> k.startsWith("logging.") && !k.startsWith("logging.level."));
	}

	@Test
	void theStartUpBannerAndSummaryAreOff() {
		assertThat(config().getProperty("spring.main.banner-mode")).isEqualTo("off");
		assertThat(config().getProperty("spring.main.log-startup-info")).isEqualTo("false");
	}
}
