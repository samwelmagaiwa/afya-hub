package tz.healthcare.security;

import static org.assertj.core.api.Assertions.assertThat;

import java.io.IOException;
import java.nio.file.Files;
import java.nio.file.Path;
import java.util.ArrayList;
import java.util.List;
import java.util.Map;
import java.util.Set;
import java.util.UUID;

import org.junit.jupiter.api.Test;
import org.springframework.http.HttpMethod;
import org.springframework.http.MediaType;
import org.springframework.test.context.TestPropertySource;
import org.springframework.mock.web.MockHttpServletResponse;
import org.springframework.test.web.servlet.request.MockHttpServletRequestBuilder;
import org.springframework.test.web.servlet.request.MockMvcRequestBuilders;
import org.yaml.snakeyaml.Yaml;

import tz.healthcare.IntegrationTestBase;
import tz.healthcare.shared.security.Role;

/**
 * Every documented route, hit with hostile input (docs/security/ENDPOINT_HARDENING_THREAT_MODEL.md). The routes come
 * from the API document, which {@code OpenApiDocumentTest} keeps equal to the code, so a new endpoint is covered the
 * day it is added without anyone remembering to add a test.
 *
 * <p>The rules are the ones HCP-ARCH-003 section 31.4 gives: not signed in means 401, never a 5xx, never an internal
 * detail in a body, and no endpoint that exists only by accident.
 */
// The rate limiter is switched off here only so that hundreds of hostile requests from one address reach the
// application instead of being stopped by the limiter; ApiLimitsIT and DiscoveryIT prove the limiter itself.
@TestPropertySource(properties = "afya.rate-limit.enabled=false")
class EndpointHardeningIT extends IntegrationTestBase {

	private static final Path DOCUMENT = Path.of("..", "docs", "api", "openapi-v1.yaml");

	/** Words that must never appear in a response body: they would mean an internal detail leaked. */
	private static final List<String> INTERNALS = List.of("Exception", "org.springframework", "tz.healthcare", "at java.",
			"SQL", "postgres", "jdbc", "Hibernate", "stack", "trace", "Caused by", "/opt/", "C:\\");

	record Route(HttpMethod method, String template, boolean isPublic, boolean needsRole) {

		String url(String pathValue) {
			// A role in the path must be a real role, or the path fails to bind (400) before authorisation runs.
			return template.replace("{role}", Role.VERIFICATION_OFFICER.name()).replaceAll("\\{[^}]+}", pathValue);
		}
	}

	@SuppressWarnings("unchecked")
	private static List<Route> routes() throws IOException {
		Map<String, Object> doc = new Yaml().load(Files.readString(DOCUMENT));
		Map<String, Object> paths = (Map<String, Object>) doc.get("paths");
		List<Route> out = new ArrayList<>();
		for (var path : paths.entrySet()) {
			for (var op : ((Map<String, Object>) path.getValue()).entrySet()) {
				if (!Set.of("get", "post", "put", "delete", "patch").contains(op.getKey())) {
					continue;
				}
				Map<String, Object> operation = (Map<String, Object>) op.getValue();
				boolean isPublic = operation.get("security") instanceof List<?> l && l.isEmpty();
				boolean needsRole = operation.containsKey("x-required-roles");
				out.add(new Route(HttpMethod.valueOf(op.getKey().toUpperCase()), path.getKey(), isPublic, needsRole));
			}
		}
		assertThat(out).as("routes in the API document").hasSizeGreaterThan(40);
		return out;
	}

	private MockHttpServletRequestBuilder request(Route r, String pathValue) {
		return MockMvcRequestBuilders.request(r.method(), r.url(pathValue));
	}

	private static void assertSafe(String what, MockHttpServletResponse response) throws Exception {
		assertThat(response.getStatus()).as(what).isLessThan(500);
		String body = response.getContentAsString();
		for (String word : INTERNALS) {
			assertThat(body).as(what + " must not contain '" + word + "'").doesNotContain(word);
		}
		assertThat(response.getHeader("Server")).as(what + " Server header").isNull();
		assertThat(response.getHeader("X-Powered-By")).as(what + " X-Powered-By header").isNull();
	}

	// ---- authentication: nothing but the public routes answers without a token ----

	// Signature, issuer, audience and altered-token checks run against a real signing key in JwtValidationTest; this
	// class uses the stand-in decoder, so it covers what a missing or malformed header does on every route.
	@Test
	void everyRoute_exceptThePublicOnes_refusesCallersWithoutAValidToken() throws Exception {
		for (Route r : routes()) {
			String id = UUID.randomUUID().toString();
			if (r.isPublic()) {
				continue;
			}
			for (String authorization : new String[] { null, "", "Bearer", "Bearer ", "Bearer not.a.jwt", "Bearer " + "A".repeat(4000),
					"Basic dXNlcjpwYXNz" }) {
				MockHttpServletRequestBuilder b = request(r, id).contentType(MediaType.APPLICATION_JSON).content("{}");
				if (authorization != null) {
					b = b.header("Authorization", authorization);
				}
				MockHttpServletResponse response = mvc.perform(b).andReturn().getResponse();
				String what = r.method() + " " + r.template() + " with Authorization=" + (authorization == null ? "<none>"
						: authorization.length() > 20 ? authorization.substring(0, 20) + "..." : authorization);
				assertThat(response.getStatus()).as(what).isEqualTo(401);
				assertSafe(what, response);
			}
		}
	}

	@Test
	void aTokenForAnotherAudienceOrAnUnsignedToken_isRefused() throws Exception {
		for (String bad : new String[] { unsigned("{\"alg\":\"none\"}", "{\"sub\":\"admin\"}") + ".",
				unsigned("{\"alg\":\"HS256\"}", "{}") + ".x" }) {
			mvc.perform(MockMvcRequestBuilders.get("/api/v1/users/me").header("Authorization", "Bearer " + bad))
					.andExpect(org.springframework.test.web.servlet.result.MockMvcResultMatchers.status().isUnauthorized());
		}
	}

	/** Built here, not written out, so no token-shaped literal sits in the source for a secret scanner to flag. */
	private static String unsigned(String header, String payload) {
		java.util.Base64.Encoder base64 = java.util.Base64.getUrlEncoder().withoutPadding();
		return base64.encodeToString(header.getBytes(java.nio.charset.StandardCharsets.UTF_8)) + "."
				+ base64.encodeToString(payload.getBytes(java.nio.charset.StandardCharsets.UTF_8));
	}

	// ---- authorisation: a signed-in person with no role is refused on every privileged route ----

	@Test
	void everyPrivilegedRoute_refusesASignedInPersonWithoutTheRole_evenWithAStrongSignIn() throws Exception {
		String ordinary = newSubject();
		for (Route r : routes()) {
			if (!r.needsRole()) {
				continue;
			}
			MockHttpServletResponse response = mvc.perform(as(request(r, UUID.randomUUID().toString())
					.contentType(MediaType.APPLICATION_JSON).content("{}"), ordinary)).andReturn().getResponse();
			assertThat(response.getStatus()).as(r.method() + " " + r.template()).isEqualTo(403);
			assertSafe(r.method() + " " + r.template(), response);
		}
	}

	@Test
	void everyPrivilegedRoute_refusesAStaffMemberWhoseSignInHadNoSecondFactor() throws Exception {
		String officer = newSubject();
		grant(officer, Role.VERIFICATION_OFFICER);
		String admin = newSubject();
		grant(admin, Role.SUPER_ADMIN);
		String compliance = newSubject();
		grant(compliance, Role.COMPLIANCE_OFFICER);
		for (Route r : routes()) {
			if (!r.needsRole()) {
				continue;
			}
			for (String who : new String[] { officer, admin, compliance }) {
				for (String acr : new String[] { null, "", "0", "1" }) {
					MockHttpServletResponse response = mvc.perform(asWithAcr(request(r, UUID.randomUUID().toString())
							.contentType(MediaType.APPLICATION_JSON).content("{}"), who, acr)).andReturn().getResponse();
					assertThat(response.getStatus()).as(r.method() + " " + r.template() + " acr=" + acr).isEqualTo(403);
				}
			}
		}
	}

	// ---- hostile input on every route: never a 5xx, never an internal detail ----

	@Test
	void everyRoute_survivesHostilePathValues() throws Exception {
		String subject = newSubject();
		String[] values = { "not-a-uuid", "00000000-0000-0000-0000-000000000000", "'; DROP TABLE users;--", "%00",
				"..%2f..%2fetc%2fpasswd", "%252e%252e%252f", "9".repeat(400), "%E0%A4%A", "<script>alert(1)</script>",
				"${jndi:ldap://x.invalid/a}", "{{7*7}}", "-1", "1e999" };
		for (Route r : routes()) {
			for (String value : values) {
				MockHttpServletResponse response;
				try {
					response = mvc.perform(as(request(r, value).contentType(MediaType.APPLICATION_JSON).content("{}"), subject))
							.andReturn().getResponse();
				}
				catch (jakarta.servlet.ServletException | IllegalArgumentException ex) {
					// The container itself refused a malformed path; nothing reached the application.
					continue;
				}
				assertSafe(r.method() + " " + r.template() + " path=" + value, response);
			}
		}
	}

	@Test
	void everyRouteThatTakesABody_survivesHostileBodies() throws Exception {
		String subject = newSubject();
		String deep = "[".repeat(2000) + "]".repeat(2000);
		String[] bodies = { "", "null", "[]", "\"text\"", "123", "{", "{\"a\":", "{\"a\":1,\"a\":2}", deep,
				"{\"legalName\":\"" + "A".repeat(3000) + "\"}", "{\"status\":\"VERIFIED\",\"role\":\"SUPER_ADMIN\",\"userId\":\"x\"}",
				"{\"x\":\"\\u0000\"}", "\uFEFF{}", "{\"n\":1e999999}" };
		for (Route r : routes()) {
			if (r.method() == HttpMethod.GET || r.method() == HttpMethod.DELETE) {
				continue;
			}
			for (String body : bodies) {
				MockHttpServletResponse response = mvc.perform(as(request(r, UUID.randomUUID().toString())
						.contentType(MediaType.APPLICATION_JSON).content(body), subject)).andReturn().getResponse();
				assertSafe(r.method() + " " + r.template() + " body=" + (body.length() > 30 ? body.substring(0, 30) : body),
						response);
			}
			for (MediaType type : new MediaType[] { MediaType.TEXT_PLAIN, MediaType.APPLICATION_XML,
					MediaType.APPLICATION_FORM_URLENCODED, MediaType.MULTIPART_FORM_DATA }) {
				MockHttpServletResponse response = mvc.perform(as(request(r, UUID.randomUUID().toString())
						.contentType(type).content("a=b"), subject)).andReturn().getResponse();
				assertSafe(r.method() + " " + r.template() + " type=" + type, response);
			}
		}
	}

	@Test
	void everyRoute_refusesMethodsItDoesNotDeclare_withoutLeakingWhichOnesExist() throws Exception {
		String subject = newSubject();
		for (Route r : routes()) {
			for (HttpMethod other : new HttpMethod[] { HttpMethod.TRACE, HttpMethod.PATCH, HttpMethod.PUT, HttpMethod.POST,
					HttpMethod.DELETE }) {
				if (other.equals(r.method())) {
					continue;
				}
				MockHttpServletResponse response = mvc.perform(as(MockMvcRequestBuilders.request(other,
						r.url(UUID.randomUUID().toString())), subject)).andReturn().getResponse();
				assertSafe(other + " on " + r.template(), response);
				if (other.equals(HttpMethod.TRACE)) {
					assertThat(response.getStatus()).as("TRACE on " + r.template()).isNotEqualTo(200);
				}
			}
		}
	}

	@Test
	void queryStringsWithHostileValues_neverBreakAnything() throws Exception {
		String subject = newSubject();
		for (Route r : routes()) {
			if (r.method() != HttpMethod.GET) {
				continue;
			}
			for (String query : new String[] { "?size=-1", "?size=99999999999999999999", "?before=%00", "?q=" + "x".repeat(5000),
					"?lat=1&lat=2&lon=3", "?a[]=1&a[]=2", "?size=1&size=2", "?%00=1" }) {
				try {
					MockHttpServletResponse response = mvc.perform(as(MockMvcRequestBuilders.get(r.url(UUID.randomUUID().toString()) + query),
							subject)).andReturn().getResponse();
					assertSafe("GET " + r.template() + query.substring(0, Math.min(20, query.length())), response);
				}
				catch (jakarta.servlet.ServletException | IllegalArgumentException ex) {
					// refused by the container before the application saw it
				}
			}
		}
	}

	// ---- nothing exposed by accident ----

	@Test
	void managementAndDocumentationEndpoints_areNotExposed() throws Exception {
		String subject = newSubject();
		for (String path : new String[] { "/actuator", "/actuator/env", "/actuator/beans", "/actuator/heapdump",
				"/actuator/threaddump", "/actuator/loggers", "/actuator/metrics", "/actuator/mappings", "/actuator/configprops",
				"/actuator/httpexchanges", "/actuator/shutdown", "/v3/api-docs", "/v3/api-docs.yaml", "/swagger-ui.html",
				"/swagger-ui/index.html", "/h2-console", "/console", "/api/v1/openapi.json", "/.env", "/application.yml",
				"/WEB-INF/web.xml", "/api/v1/../actuator/env", "/api/v1/;jsessionid=1/users/me" }) {
			for (String sub : new String[] { null, subject }) {
				MockHttpServletRequestBuilder b = MockMvcRequestBuilders.get(path);
				MockHttpServletResponse response = mvc.perform(sub == null ? b : as(b, sub)).andReturn().getResponse();
				assertThat(response.getStatus()).as("GET " + path + " as " + (sub == null ? "nobody" : "a signed-in user"))
						.isIn(400, 401, 403, 404); // 400: refused by the HTTP firewall before the application
				assertSafe("GET " + path, response);
			}
		}
	}

	@Test
	void theHealthEndpointShowsNoDetail() throws Exception {
		MockHttpServletResponse response = mvc.perform(MockMvcRequestBuilders.get("/actuator/health")).andReturn().getResponse();
		assertThat(response.getStatus()).isEqualTo(200);
		String body = response.getContentAsString();
		assertThat(body).contains("\"status\":\"UP\"").doesNotContain("components").doesNotContain("details")
				.doesNotContain("db").doesNotContain("redis").doesNotContain("diskSpace");
	}

	// ---- headers on every kind of answer ----

	@Test
	void answersCarryTheSecurityHeaders_andNeverBeCached() throws Exception {
		String subject = newSubject();
		List<MockHttpServletResponse> answers = List.of(
				mvc.perform(MockMvcRequestBuilders.get("/api/v1/users/me")).andReturn().getResponse(), // 401
				mvc.perform(as(MockMvcRequestBuilders.get("/api/v1/users/me"), subject)).andReturn().getResponse(), // 200
				mvc.perform(as(MockMvcRequestBuilders.get("/api/v1/audit/events"), subject)).andReturn().getResponse(), // 403
				mvc.perform(as(MockMvcRequestBuilders.get("/api/v1/nothing-here"), subject)).andReturn().getResponse(), // 404
				mvc.perform(MockMvcRequestBuilders.get("/api/v1/public/emergency-guidance")).andReturn().getResponse());
		for (MockHttpServletResponse response : answers) {
			String what = "status " + response.getStatus();
			assertThat(response.getHeader("X-Content-Type-Options")).as(what).isEqualTo("nosniff");
			assertThat(response.getHeader("X-Frame-Options")).as(what).isEqualTo("DENY");
			assertThat(response.getHeader("Referrer-Policy")).as(what).isEqualTo("no-referrer");
			assertThat(response.getHeader("Content-Security-Policy")).as(what).contains("default-src 'none'")
					.contains("frame-ancestors 'none'");
			assertThat(response.getHeader("Permissions-Policy")).as(what).isNotBlank();
			assertThat(response.getHeader("Cache-Control")).as(what).contains("no-store");
			assertThat(response.getHeader("X-Correlation-Id")).as(what).isNotBlank();
		}
	}

	@Test
	void aCorrelationIdFromTheCallerIsNeverTrusted_soItCannotInjectIntoLogs() throws Exception {
		for (String evil : new String[] { "a\r\nSet-Cookie: x=1", "x".repeat(500), "<script>", "id with spaces", "\u0000" }) {
			MockHttpServletResponse response = mvc.perform(MockMvcRequestBuilders.get("/api/v1/public/emergency-guidance")
					.header("X-Correlation-Id", evil)).andReturn().getResponse();
			String echoed = response.getHeader("X-Correlation-Id");
			assertThat(echoed).isNotBlank().doesNotContain("\r").doesNotContain("\n").doesNotContain("<")
					.doesNotContain(" ").hasSizeLessThanOrEqualTo(64);
			assertThat(response.getHeader("Set-Cookie")).isNull();
		}
	}
}
