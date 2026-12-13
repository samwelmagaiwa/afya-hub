package tz.healthcare.modules.compliance;

import static org.springframework.test.web.servlet.request.MockMvcRequestBuilders.get;
import static org.springframework.test.web.servlet.request.MockMvcRequestBuilders.post;
import static org.springframework.test.web.servlet.result.MockMvcResultMatchers.header;
import static org.springframework.test.web.servlet.result.MockMvcResultMatchers.status;

import org.junit.jupiter.api.Test;
import org.springframework.http.MediaType;
import org.springframework.test.context.TestPropertySource;

import tz.healthcare.IntegrationTestBase;

/** Threat model PHASE1_THREAT_MODEL.md: abuse limits and oversized requests, against the real Redis counters. */
@TestPropertySource(properties = {
		"afya.rate-limit.anonymous-requests-per-minute=5",
		"afya.rate-limit.requests-per-minute=1000",
		"afya.rate-limit.strict-paths.[/api/v1/patients]=3",
		"afya.limits.max-body-bytes=2048" })
class ApiLimitsIT extends IntegrationTestBase {

	@Test
	void anonymousCallers_areLimitedPerAddress_withRetryAfter() throws Exception {
		int tooMany = 0;
		for (int i = 0; i < 12; i++) {
			var result = mvc.perform(get("/api/v1/public/emergency-guidance").with(r -> {
				r.setRemoteAddr("203.0.113.10");
				return r;
			}));
			if (result.andReturn().getResponse().getStatus() == 429) {
				tooMany++;
				result.andExpect(header().exists("Retry-After"));
			}
		}
		org.assertj.core.api.Assertions.assertThat(tooMany).isGreaterThanOrEqualTo(6);
		// A different address is not affected.
		mvc.perform(get("/api/v1/public/emergency-guidance").with(r -> {
			r.setRemoteAddr("203.0.113.11");
			return r;
		})).andExpect(status().isOk());
	}

	@Test
	void sensitiveWrites_haveAStricterLimit_perUser() throws Exception {
		String sub = newSubject();
		String other = newSubject();
		// The limit is 3 a minute, counted per calendar minute. If the run straddles a minute change the counter
		// restarts once, so allow up to two windows' worth before insisting on the refusal.
		int allowed = 0;
		boolean refused = false;
		for (int i = 0; i < 8 && !refused; i++) {
			var result = mvc.perform(json(as(post("/api/v1/patients/me"), sub), "{}"));
			if (result.andReturn().getResponse().getStatus() == 429) {
				result.andExpect(header().exists("Retry-After"));
				refused = true;
			}
			else {
				result.andExpect(status().isBadRequest());
				allowed++;
			}
		}
		org.assertj.core.api.Assertions.assertThat(refused).isTrue();
		org.assertj.core.api.Assertions.assertThat(allowed).isBetween(3, 6);
		// Reading is not throttled by the write limit, and another user is unaffected.
		mvc.perform(as(get("/api/v1/users/me"), sub)).andExpect(status().isOk());
		mvc.perform(json(as(post("/api/v1/patients/me"), other), "{}")).andExpect(status().isBadRequest());
	}

	@Test
	void facilitySearch_hasItsOwnLowerLimit_soItCannotBeUsedToScrape() throws Exception {
		String sub = newSubject();
		int allowed = 0;
		boolean refused = false;
		for (int i = 0; i < 70 && !refused; i++) {
			var result = mvc.perform(as(get("/api/v1/facilities/search").param("q", "Mwanga"), sub));
			if (result.andReturn().getResponse().getStatus() == 429) {
				result.andExpect(header().exists("Retry-After"));
				refused = true;
			}
			else {
				result.andExpect(status().isOk());
				allowed++;
			}
		}
		org.assertj.core.api.Assertions.assertThat(refused).isTrue();
		// 30 a minute, or up to two windows' worth if the run straddles a minute change; far below the general 120
		org.assertj.core.api.Assertions.assertThat(allowed).isBetween(30, 60);
		// other reads keep their own, higher allowance
		mvc.perform(as(get("/api/v1/users/me"), sub)).andExpect(status().isOk());
	}

	@Test
	void oversizedBodies_areRefusedBeforeParsing() throws Exception {
		String sub = newSubject();
		String big = "{\"legalName\":\"" + "A".repeat(5000) + "\"}";
		mvc.perform(json(as(post("/api/v1/facilities"), sub), big)).andExpect(status().isContentTooLarge());
	}

	@Test
	void aBodyWithoutADeclaredLength_isRefused() throws Exception {
		String sub = newSubject();
		mvc.perform(as(post("/api/v1/facilities"), sub).header("Transfer-Encoding", "chunked")
				.contentType(MediaType.APPLICATION_JSON).content("{}")).andExpect(status().isLengthRequired());
	}
}
