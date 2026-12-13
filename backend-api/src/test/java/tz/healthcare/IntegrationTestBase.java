package tz.healthcare;

import static org.springframework.test.web.servlet.request.MockMvcRequestBuilders.get;
import static org.springframework.test.web.servlet.result.MockMvcResultMatchers.status;

import java.time.Instant;
import java.util.List;
import java.util.UUID;

import org.springframework.beans.factory.annotation.Autowired;
import org.springframework.boot.test.context.SpringBootTest;
import org.springframework.boot.test.context.TestConfiguration;
import org.springframework.boot.webmvc.test.autoconfigure.AutoConfigureMockMvc;
import org.springframework.context.annotation.Bean;
import org.springframework.context.annotation.Import;
import org.springframework.context.annotation.Primary;
import org.springframework.http.HttpHeaders;
import org.springframework.http.MediaType;
import org.springframework.jdbc.core.JdbcTemplate;
import org.springframework.security.oauth2.jwt.BadJwtException;
import org.springframework.security.oauth2.jwt.Jwt;
import org.springframework.security.oauth2.jwt.JwtDecoder;
import org.springframework.test.context.ActiveProfiles;
import org.springframework.test.web.servlet.MockMvc;
import org.springframework.test.web.servlet.ResultActions;
import org.springframework.test.web.servlet.request.MockHttpServletRequestBuilder;

import com.jayway.jsonpath.JsonPath;

import tz.healthcare.shared.security.Role;

/**
 * Base for tests that run the whole application against real PostgreSQL/PostGIS, Redis and RabbitMQ containers
 * (needs Docker). Requests go through the real security chain, the real actor lookup in the database and the real
 * module wiring. Only token signature checking is replaced: the test decoder accepts {@code t.<base64url(subject)>} (and
 * {@code subject|<role>} inside) to put an untrusted role claim in the token). Signature, issuer, audience and expiry
 * checks are proved separately by {@code JwtValidationTest}.
 */
@SpringBootTest
@AutoConfigureMockMvc
@Import({ TestcontainersConfiguration.class, IntegrationTestBase.TestTokens.class })
@ActiveProfiles("test")
public abstract class IntegrationTestBase {

	@TestConfiguration(proxyBeanMethods = false)
	static class TestTokens {

		@Bean
		@Primary
		JwtDecoder testJwtDecoder() {
			return token -> {
				// "t." tokens stand for a sign-in with a second factor (acr 2), which is what a portal user has.
				// "ta." tokens carry the acr given by the test (or none), for the MFA tests.
				boolean plain = token.startsWith("t.");
				if (!plain && !token.startsWith("ta.")) {
					throw new BadJwtException("not a test token");
				}
				String decoded = new String(java.util.Base64.getUrlDecoder().decode(token.substring(plain ? 2 : 3)),
						java.nio.charset.StandardCharsets.UTF_8);
				String acr = "2";
				if (!plain) {
					int split = decoded.indexOf('\n');
					String claim = decoded.substring(0, split);
					acr = claim.equals("<absent>") ? null : claim;
					decoded = decoded.substring(split + 1);
				}
				String[] parts = decoded.split("\\|", 2);
				Jwt.Builder jwt = Jwt.withTokenValue(token).header("alg", "none").subject(parts[0])
						.issuer("http://localhost:0/realms/test").audience(List.of("afya-api"))
						.issuedAt(Instant.now()).expiresAt(Instant.now().plusSeconds(300));
				if (acr != null) {
					jwt.claim("acr", acr);
				}
				if (parts.length == 2) {
					jwt.claim("roles", List.of(parts[1])).claim("realm_access", java.util.Map.of("roles", List.of(parts[1])));
				}
				return jwt.build();
			};
		}
	}

	@Autowired
	protected MockMvc mvc;

	/** A connection with full rights, used to set up state and to look at what is really stored. */
	@Autowired
	protected JdbcTemplate jdbc;

	protected static String newSubject() {
		return "u-" + UUID.randomUUID();
	}

	/** The test token for a subject. {@code subject|ROLE} puts an untrusted role claim in the token. */
	protected static String token(String subjectAndClaims) {
		return "t." + java.util.Base64.getUrlEncoder().withoutPadding()
				.encodeToString(subjectAndClaims.getBytes(java.nio.charset.StandardCharsets.UTF_8));
	}

	/** A token for a sign-in that reached the given {@code acr} level; {@code null} leaves the claim out. */
	protected static String tokenWithAcr(String subject, String acr) {
		String payload = (acr == null ? "<absent>" : acr) + "\n" + subject;
		return "ta." + java.util.Base64.getUrlEncoder().withoutPadding()
				.encodeToString(payload.getBytes(java.nio.charset.StandardCharsets.UTF_8));
	}

	protected static MockHttpServletRequestBuilder asWithAcr(MockHttpServletRequestBuilder request, String subject,
			String acr) {
		return request.header(HttpHeaders.AUTHORIZATION, "Bearer " + tokenWithAcr(subject, acr));
	}

	protected static MockHttpServletRequestBuilder as(MockHttpServletRequestBuilder request, String subject) {
		return request.header(HttpHeaders.AUTHORIZATION, "Bearer " + token(subject));
	}

	protected static MockHttpServletRequestBuilder json(MockHttpServletRequestBuilder request, String body) {
		return request.contentType(MediaType.APPLICATION_JSON).content(body);
	}

	protected static String read(ResultActions result, String path) throws Exception {
		Object value = JsonPath.read(result.andReturn().getResponse().getContentAsString(), path);
		return value == null ? null : value.toString();
	}

	protected static String body(ResultActions result) throws Exception {
		return result.andReturn().getResponse().getContentAsString();
	}

	/** The id of the platform account for a subject; the account is created on first sight. */
	protected UUID userId(String subject) throws Exception {
		return UUID.fromString(read(mvc.perform(as(get("/api/v1/users/me"), subject)).andExpect(status().isOk()), "$.id"));
	}

	/** Gives a role directly in the database, the way the first administrator is set up. */
	protected UUID grant(String subject, Role role) throws Exception {
		UUID id = userId(subject);
		jdbc.update("insert into identity.user_roles (user_id, role_code) values (?, ?) on conflict do nothing", id,
				role.name());
		return id;
	}

	protected long auditCount(String action, UUID actor) {
		Long n = jdbc.queryForObject(
				"select count(*) from audit.audit_events where action = ? and actor_user_id = ?", Long.class, action, actor);
		return n == null ? 0 : n;
	}
}
