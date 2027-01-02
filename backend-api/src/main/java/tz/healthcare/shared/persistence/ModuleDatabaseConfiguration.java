package tz.healthcare.shared.persistence;

import org.springframework.boot.context.properties.EnableConfigurationProperties;
import org.springframework.boot.jdbc.autoconfigure.JdbcConnectionDetails;
import org.springframework.context.annotation.Bean;
import org.springframework.context.annotation.Configuration;
import org.springframework.jdbc.core.simple.JdbcClient;
import org.springframework.jdbc.datasource.DataSourceTransactionManager;

/**
 * One JDBC client and one transaction manager per module that owns tables, each bound to that module's own
 * database role. Beans are named {@code <schema>Jdbc} and {@code <schema>Tx}; modules inject them by name and use
 * {@code @Transactional("<schema>Tx")}. All SQL uses bound parameters.
 */
@Configuration
@EnableConfigurationProperties(ModuleDatabaseProperties.class)
class ModuleDatabaseConfiguration {

	@Bean
	ModuleDataSources moduleDataSources(JdbcConnectionDetails base, ModuleDatabaseProperties properties) {
		return new ModuleDataSources(base, properties);
	}

	@Bean("identityJdbc")
	JdbcClient identityJdbc(ModuleDataSources sources) {
		return JdbcClient.create(sources.forModule("identity"));
	}

	@Bean("identityTx")
	DataSourceTransactionManager identityTx(ModuleDataSources sources) {
		return new DataSourceTransactionManager(sources.forModule("identity"));
	}

	@Bean("patientsJdbc")
	JdbcClient patientsJdbc(ModuleDataSources sources) {
		return JdbcClient.create(sources.forModule("patients"));
	}

	@Bean("patientsTx")
	DataSourceTransactionManager patientsTx(ModuleDataSources sources) {
		return new DataSourceTransactionManager(sources.forModule("patients"));
	}

	@Bean("professionalsJdbc")
	JdbcClient professionalsJdbc(ModuleDataSources sources) {
		return JdbcClient.create(sources.forModule("professionals"));
	}

	@Bean("professionalsTx")
	DataSourceTransactionManager professionalsTx(ModuleDataSources sources) {
		return new DataSourceTransactionManager(sources.forModule("professionals"));
	}

	@Bean("facilitiesJdbc")
	JdbcClient facilitiesJdbc(ModuleDataSources sources) {
		return JdbcClient.create(sources.forModule("facilities"));
	}

	@Bean("facilitiesTx")
	DataSourceTransactionManager facilitiesTx(ModuleDataSources sources) {
		return new DataSourceTransactionManager(sources.forModule("facilities"));
	}

	@Bean("appointmentsJdbc")
	JdbcClient appointmentsJdbc(ModuleDataSources sources) {
		return JdbcClient.create(sources.forModule("appointments"));
	}

	@Bean("appointmentsTx")
	DataSourceTransactionManager appointmentsTx(ModuleDataSources sources) {
		return new DataSourceTransactionManager(sources.forModule("appointments"));
	}

	@Bean("notificationsJdbc")
	JdbcClient notificationsJdbc(ModuleDataSources sources) {
		return JdbcClient.create(sources.forModule("notifications"));
	}

	@Bean("notificationsTx")
	DataSourceTransactionManager notificationsTx(ModuleDataSources sources) {
		return new DataSourceTransactionManager(sources.forModule("notifications"));
	}

	@Bean("encountersJdbc")
	JdbcClient encountersJdbc(ModuleDataSources sources) {
		return JdbcClient.create(sources.forModule("encounters"));
	}

	@Bean("encountersTx")
	DataSourceTransactionManager encountersTx(ModuleDataSources sources) {
		return new DataSourceTransactionManager(sources.forModule("encounters"));
	}

	@Bean("followupJdbc")
	JdbcClient followupJdbc(ModuleDataSources sources) {
		return JdbcClient.create(sources.forModule("followup"));
	}

	@Bean("followupTx")
	DataSourceTransactionManager followupTx(ModuleDataSources sources) {
		return new DataSourceTransactionManager(sources.forModule("followup"));
	}

	@Bean("pharmacyJdbc")
	JdbcClient pharmacyJdbc(ModuleDataSources sources) {
		return JdbcClient.create(sources.forModule("pharmacy"));
	}

	@Bean("pharmacyTx")
	DataSourceTransactionManager pharmacyTx(ModuleDataSources sources) {
		return new DataSourceTransactionManager(sources.forModule("pharmacy"));
	}

	@Bean("laboratoryJdbc")
	JdbcClient laboratoryJdbc(ModuleDataSources sources) {
		return JdbcClient.create(sources.forModule("laboratory"));
	}

	@Bean("laboratoryTx")
	DataSourceTransactionManager laboratoryTx(ModuleDataSources sources) {
		return new DataSourceTransactionManager(sources.forModule("laboratory"));
	}

	@Bean("radiologyJdbc")
	JdbcClient radiologyJdbc(ModuleDataSources sources) {
		return JdbcClient.create(sources.forModule("radiology"));
	}

	@Bean("radiologyTx")
	DataSourceTransactionManager radiologyTx(ModuleDataSources sources) {
		return new DataSourceTransactionManager(sources.forModule("radiology"));
	}

	@Bean("clinicalJdbc")
	JdbcClient clinicalJdbc(ModuleDataSources sources) {
		return JdbcClient.create(sources.forModule("clinical"));
	}

	@Bean("clinicalTx")
	DataSourceTransactionManager clinicalTx(ModuleDataSources sources) {
		return new DataSourceTransactionManager(sources.forModule("clinical"));
	}

	@Bean("paymentsJdbc")
	JdbcClient paymentsJdbc(ModuleDataSources sources) {
		return JdbcClient.create(sources.forModule("payments"));
	}

	@Bean("paymentsTx")
	DataSourceTransactionManager paymentsTx(ModuleDataSources sources) {
		return new DataSourceTransactionManager(sources.forModule("payments"));
	}

	@Bean("nursingJdbc")
	JdbcClient nursingJdbc(ModuleDataSources sources) {
		return JdbcClient.create(sources.forModule("nursing"));
	}

	@Bean("nursingTx")
	DataSourceTransactionManager nursingTx(ModuleDataSources sources) {
		return new DataSourceTransactionManager(sources.forModule("nursing"));
	}

	@Bean("telehealthJdbc")
	JdbcClient telehealthJdbc(ModuleDataSources sources) {
		return JdbcClient.create(sources.forModule("telehealth"));
	}

	@Bean("telehealthTx")
	DataSourceTransactionManager telehealthTx(ModuleDataSources sources) {
		return new DataSourceTransactionManager(sources.forModule("telehealth"));
	}

	@Bean("auditJdbc")
	JdbcClient auditJdbc(ModuleDataSources sources) {
		return JdbcClient.create(sources.forModule("audit"));
	}

	@Bean("auditTx")
	DataSourceTransactionManager auditTx(ModuleDataSources sources) {
		return new DataSourceTransactionManager(sources.forModule("audit"));
	}
}
