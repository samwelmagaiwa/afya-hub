package tz.healthcare.modules.facility;

import static org.assertj.core.api.Assertions.assertThat;
import static org.springframework.test.web.servlet.request.MockMvcRequestBuilders.patch;
import static org.springframework.test.web.servlet.request.MockMvcRequestBuilders.post;
import static org.springframework.test.web.servlet.result.MockMvcResultMatchers.status;

import org.junit.jupiter.api.Test;

import tz.healthcare.SharedTestState;

/**
 * Stored XSS defence in depth: free text that other people's screens will show cannot carry markup or control
 * characters, in the facility and professional modules. Ordinary punctuation is still fine.
 */
class FreeTextSafetyIT extends FacilityTestBase {

	private static final String[] BAD = { "<script>alert(1)</script>", "Clinic <b>bold</b>", "x > y", "line\\nbreak",
			"tab\\there", "nul\\u0000byte" };

	@Test
	void facilityTextFields_refuseMarkupAndControlCharacters_andAcceptOrdinaryPunctuation() throws Exception {
		String admin = newSubject();
		String facility = register(admin);
		for (String bad : BAD) {
			for (String field : new String[] { "tradingName", "addressText" }) {
				int code = mvc.perform(json(as(patch("/api/v1/facilities/" + facility + "/profile"), admin),
						"{\"" + field + "\":\"" + bad + " Plot 5\"}")).andReturn().getResponse().getStatus();
				assertThat(code).as(field + ": " + bad).isEqualTo(422);
			}
			int branch = mvc.perform(json(as(post("/api/v1/facilities/" + facility + "/branches"), admin),
					"{\"name\":\"" + bad + "\",\"addressText\":\"Plot 1, Kinondoni\",\"latitude\":-6.78,\"longitude\":39.25}"))
					.andReturn().getResponse().getStatus();
			assertThat(branch).as("branch: " + bad).isEqualTo(422);
		}
		// at registration too
		int register = mvc.perform(json(as(post("/api/v1/facilities"), newSubject()),
				valid().replace("Mwanga Clinic", "<img src=x onerror=alert(1)>"))).andReturn().getResponse().getStatus();
		assertThat(register).isEqualTo(422);
		// ordinary punctuation is fine
		mvc.perform(json(as(patch("/api/v1/facilities/" + facility + "/profile"), admin),
				"{\"tradingName\":\"Smith & Sons' Clinic (Mwanga) - Ltd.\"}")).andExpect(status().isOk());
		assertThat(jdbc.queryForObject("select count(*) from facilities.facility_change_events where new_value like '%<%'",
				Long.class)).isZero();
	}

	@Test
	void professionalTextFields_refuseMarkup() throws Exception {
		String sub = newSubject();
		String lookup = read(mvc.perform(json(as(post("/api/v1/professional-registry/lookups"), sub), """
				{"profession":"NURSE","jurisdiction":"TZ-MAINLAND","registrationNumber":"TNMC/%d"}"""
				.formatted(SharedTestState.nextRegistrationNumber()))).andExpect(status().isCreated()), "$.lookupId");
		// The write limit on /professionals is 10 a minute, so use a representative three.
		for (String bad : new String[] { BAD[0], BAD[2], BAD[5] }) {
			int name = mvc.perform(json(as(post("/api/v1/professionals/submissions"), sub),
					"{\"lookupId\":\"" + lookup + "\",\"displayName\":\"" + bad + "\"}")).andReturn().getResponse().getStatus();
			assertThat(name).as("displayName: " + bad).isIn(400, 422);
			int summary = mvc.perform(json(as(post("/api/v1/professionals/submissions"), sub),
					"{\"lookupId\":\"" + lookup + "\",\"displayName\":\"Neema Kimaro\",\"qualificationSummary\":\"" + bad + "\"}"))
					.andReturn().getResponse().getStatus();
			assertThat(summary).as("qualificationSummary: " + bad).isIn(400, 422);
		}
		// nothing was created by the refused attempts; the lookup is still unused, so a clean submission works
		mvc.perform(json(as(post("/api/v1/professionals/submissions"), sub),
				"{\"lookupId\":\"" + lookup + "\",\"displayName\":\"Neema O'Kimaro-Mwanga\"}")).andExpect(status().isCreated());
	}
}
