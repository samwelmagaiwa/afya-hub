package tz.healthcare.shared.security;

import static org.mockito.ArgumentMatchers.anyInt;
import static org.mockito.ArgumentMatchers.anyString;
import static org.mockito.Mockito.when;
import static org.springframework.security.test.web.servlet.request.SecurityMockMvcRequestPostProcessors.jwt;
import static org.springframework.test.web.servlet.request.MockMvcRequestBuilders.get;
import static org.springframework.test.web.servlet.request.MockMvcRequestBuilders.options;
import static org.springframework.test.web.servlet.result.MockMvcResultMatchers.content;
import static org.springframework.test.web.servlet.result.MockMvcResultMatchers.header;
import static org.springframework.test.web.servlet.result.MockMvcResultMatchers.jsonPath;
import static org.springframework.test.web.servlet.result.MockMvcResultMatchers.status;

import org.junit.jupiter.api.BeforeEach;
import org.junit.jupiter.api.Test;
import org.springframework.beans.factory.annotation.Autowired;
import org.springframework.boot.webmvc.test.autoconfigure.WebMvcTest;
import org.springframework.context.annotation.Import;
import org.springframework.http.HttpHeaders;
import org.springframework.security.oauth2.jwt.BadJwtException;
import org.springframework.security.oauth2.jwt.JwtDecoder;
import org.springframework.test.context.ActiveProfiles;
import org.springframework.test.context.bean.override.mockito.MockitoBean;
import org.springframework.test.web.servlet.MockMvc;
import org.springframework.web.bind.annotation.GetMapping;
import org.springframework.web.bind.annotation.RestController;

import tz.healthcare.shared.api.SystemController;
import tz.healthcare.shared.audit.AuditRecorder;
import tz.healthcare.shared.error.GlobalExceptionHandler;
import tz.healthcare.shared.web.RateLimiter;

/**
 * Security baseline tests: authentication, deny by default, token rejection, security headers, CORS and
 * error leakage. They run without a database.
 */
@WebMvcTest(controllers = { SystemController.class, SecurityBaselineTest.ExplodingController.class },
		properties = "afya.security.cors.allowed-origins=https://admin.example.test")
@Import({ SecurityConfig.class, GlobalExceptionHandler.class, SecurityBaselineTest.ExplodingController.class })
@ActiveProfiles("test")
class SecurityBaselineTest {

	@Autowired
	MockMvc mvc;

	@MockitoBean
	JwtDecoder jwtDecoder;

	@MockitoBean
	ActorDirectory actorDirectory;

	@MockitoBean
	AuditRecorder auditRecorder;

	@MockitoBean
	RateLimiter rateLimiter;

	@BeforeEach
	void permitRequestsAndKnownActor() {
		when(rateLimiter.tryAcquire(anyString(), anyString(), anyInt())).thenReturn(true);
		when(actorDirectory.resolve(anyString())).thenAnswer(inv ->
				new Actor(java.util.UUID.randomUUID(), inv.getArgument(0), java.util.Set.of()));
	}

	@Test
	void requestWithoutToken_isRejectedWith401() throws Exception {
		mvc.perform(get("/api/v1/system/ping"))
				.andExpect(status().isUnauthorized())
				.andExpect(header().exists(HttpHeaders.WWW_AUTHENTICATE));
	}

	@Test
	void unknownPathWithoutToken_isStill401_notRevealing404() throws Exception {
		mvc.perform(get("/api/v1/does-not-exist")).andExpect(status().isUnauthorized());
	}

	@Test
	void invalidToken_isRejectedWith401() throws Exception {
		when(jwtDecoder.decode(anyString())).thenThrow(new BadJwtException("forged or expired"));
		mvc.perform(get("/api/v1/system/ping").header(HttpHeaders.AUTHORIZATION, "Bearer forged.token.value"))
				.andExpect(status().isUnauthorized())
				.andExpect(content().string(org.hamcrest.Matchers.not(org.hamcrest.Matchers.containsString("forged"))));
	}

	@Test
	void validToken_isAccepted() throws Exception {
		mvc.perform(get("/api/v1/system/ping").with(jwt()))
				.andExpect(status().isOk())
				.andExpect(jsonPath("$.status").value("UP"));
	}

	@Test
	void responsesCarrySecurityHeaders() throws Exception {
		mvc.perform(get("/api/v1/system/ping").with(jwt()).secure(true))
				.andExpect(header().string("X-Content-Type-Options", "nosniff"))
				.andExpect(header().string("X-Frame-Options", "DENY"))
				.andExpect(header().string("Referrer-Policy", "no-referrer"))
				.andExpect(header().exists("Content-Security-Policy"))
				.andExpect(header().exists("Strict-Transport-Security"))
				.andExpect(header().string("Cache-Control", org.hamcrest.Matchers.containsString("no-store")));
	}

	@Test
	void corsPreflightFromUnapprovedOrigin_isRefused() throws Exception {
		mvc.perform(options("/api/v1/system/ping")
				.header(HttpHeaders.ORIGIN, "https://evil.example.test")
				.header(HttpHeaders.ACCESS_CONTROL_REQUEST_METHOD, "GET"))
				.andExpect(status().isForbidden());
	}

	@Test
	void corsPreflightFromApprovedOrigin_isAllowed() throws Exception {
		mvc.perform(options("/api/v1/system/ping")
				.header(HttpHeaders.ORIGIN, "https://admin.example.test")
				.header(HttpHeaders.ACCESS_CONTROL_REQUEST_METHOD, "GET"))
				.andExpect(status().isOk())
				.andExpect(header().string(HttpHeaders.ACCESS_CONTROL_ALLOW_ORIGIN, "https://admin.example.test"));
	}

	@Test
	void unexpectedErrors_doNotLeakInternals() throws Exception {
		String body = mvc.perform(get("/api/v1/test/explode").with(jwt()))
				.andExpect(status().isInternalServerError())
				.andExpect(jsonPath("$.reference").exists())
				.andReturn().getResponse().getContentAsString();
		org.assertj.core.api.Assertions.assertThat(body)
				.doesNotContain("SELECT")
				.doesNotContain("patients.secret_table")
				.doesNotContain("ExplodingController")
				.doesNotContain("at tz.healthcare");
	}

	@Test
	void wildcardCorsOrigin_isRejectedAtConfiguration() {
		org.assertj.core.api.Assertions.assertThatThrownBy(
				() -> new SecurityProperties.Cors(java.util.List.of("*")))
				.isInstanceOf(IllegalArgumentException.class);
	}

	@RestController
	static class ExplodingController {

		@GetMapping("/api/v1/test/explode")
		String explode() {
			throw new IllegalStateException("SELECT * FROM patients.secret_table failed at /srv/app/secret.properties");
		}
	}
}
