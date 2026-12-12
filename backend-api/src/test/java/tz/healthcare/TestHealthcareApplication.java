package tz.healthcare;

import org.springframework.boot.SpringApplication;

public class TestHealthcareApplication {

	public static void main(String[] args) {
		SpringApplication.from(HealthcareApplication::main).with(TestcontainersConfiguration.class).run(args);
	}

}
