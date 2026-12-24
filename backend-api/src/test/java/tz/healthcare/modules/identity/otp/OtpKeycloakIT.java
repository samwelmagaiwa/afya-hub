package tz.healthcare.modules.identity.otp;

import static org.assertj.core.api.Assertions.assertThat;

import java.net.URI;
import java.net.URLEncoder;
import java.net.http.HttpClient;
import java.net.http.HttpRequest;
import java.net.http.HttpResponse;
import java.nio.charset.StandardCharsets;
import java.nio.file.Path;
import java.time.Duration;
import java.util.Base64;
import java.util.List;
import java.util.Map;
import java.util.UUID;
import java.util.stream.Collectors;

import org.junit.jupiter.api.Test;
import org.springframework.boot.test.context.SpringBootTest;
import org.springframework.boot.test.web.server.LocalServerPort;
import org.springframework.test.context.TestPropertySource;
import org.testcontainers.Testcontainers;
import org.testcontainers.containers.GenericContainer;
import org.testcontainers.containers.wait.strategy.Wait;
import org.testcontainers.images.builder.ImageFromDockerfile;
import org.testcontainers.utility.MountableFile;

import com.jayway.jsonpath.JsonPath;

/**
 * Phone sign-in against a real Keycloak (docs/security/OTP_LOGIN_THREAT_MODEL.md T8, T9): the image is built from
 * {@code infrastructure/keycloak/phone-otp}, started with the real realm file, and asked for tokens the way the mobile app does.
 * Keycloak reaches this test's running API through the Testcontainers host bridge. Throwaway containers only.
 */
@SpringBootTest(webEnvironment = SpringBootTest.WebEnvironment.RANDOM_PORT)
@TestPropertySource(properties = "afya.rate-limit.enabled=false")
class OtpKeycloakIT extends OtpTestBase {

	private static final String ADMIN = "kc-admin-test";
	private static final String ADMIN_SECRET = "kc-" + UUID.randomUUID();
	private static GenericContainer<?> keycloak;
	private static final HttpClient HTTP = HttpClient.newBuilder().connectTimeout(Duration.ofSeconds(5)).build();

	@LocalServerPort
	int port;

	private String base() {
		synchronized (OtpKeycloakIT.class) {
			if (keycloak == null) {
				Testcontainers.exposeHostPorts(port);
				Path dockerDir = Path.of("..", "infrastructure", "keycloak", "phone-otp").toAbsolutePath().normalize();
				Path realm = Path.of("..", "infrastructure", "keycloak", "realm-config", "afya-realm.json").toAbsolutePath().normalize();
				keycloak = new GenericContainer<>(new ImageFromDockerfile("afya-keycloak-it", false).withFileFromPath(".", dockerDir))
						.withCopyFileToContainer(MountableFile.forHostPath(realm), "/opt/keycloak/data/import/afya-realm.json")
						.withCommand("start-dev", "--import-realm")
						.withEnv("KC_BOOTSTRAP_ADMIN_USERNAME", ADMIN).withEnv("KC_BOOTSTRAP_ADMIN_PASSWORD", ADMIN_SECRET)
						.withEnv("KC_HTTP_ENABLED", "true").withEnv("KC_HOSTNAME_STRICT", "false")
						.withEnv("PORTAL_ADMIN_ORIGIN", "http://localhost:4200").withEnv("PORTAL_FACILITY_ORIGIN", "http://localhost:4201")
						.withEnv("PORTAL_PROVIDER_ORIGIN", "http://localhost:4202").withEnv("PORTAL_SUPPORT_ORIGIN", "http://localhost:4203")
						.withEnv("PORTAL_COMPLIANCE_ORIGIN", "http://localhost:4204")
						.withEnv("MOBILE_REDIRECT_URI", "tz.healthcare.afyahub:/oauth2redirect")
						.withEnv("AFYA_OTP_BACKEND_URL", "http://host.testcontainers.internal:" + port).withEnv("AFYA_OTP_INTERNAL_KEY", internalKey)
						.withExposedPorts(8080)
						.waitingFor(Wait.forHttp("/realms/afya/.well-known/openid-configuration").forPort(8080).withStartupTimeout(Duration.ofMinutes(4)));
				keycloak.start();
				Runtime.getRuntime().addShutdownHook(new Thread(() -> keycloak.stop()));
			}
			return "http://" + keycloak.getHost() + ":" + keycloak.getMappedPort(8080);
		}
	}

	private HttpResponse<String> form(String url, Map<String, String> fields) throws Exception {
		String body = fields.entrySet().stream().map(e -> URLEncoder.encode(e.getKey(), StandardCharsets.UTF_8) + "="
				+ URLEncoder.encode(e.getValue(), StandardCharsets.UTF_8)).collect(Collectors.joining("&"));
		return HTTP.send(HttpRequest.newBuilder(URI.create(url)).header("Content-Type", "application/x-www-form-urlencoded")
				.POST(HttpRequest.BodyPublishers.ofString(body)).timeout(Duration.ofSeconds(30)).build(), HttpResponse.BodyHandlers.ofString());
	}

	private HttpResponse<String> phoneSignIn(UUID challenge, String code) throws Exception {
		return form(base() + "/realms/afya/protocol/openid-connect/token", Map.of("client_id", "afya-mobile", "grant_type", "password",
				"scope", "openid", "otp_challenge", challenge.toString(), "otp_code", code));
	}

	private static String claims(String jwt) {
		return new String(Base64.getUrlDecoder().decode(jwt.split("\\.")[1]), StandardCharsets.UTF_8);
	}

	private String adminToken() throws Exception {
		HttpResponse<String> r = form(base() + "/realms/master/protocol/openid-connect/token",
				Map.of("client_id", "admin-cli", "grant_type", "password", "username", ADMIN, "password", ADMIN_SECRET));
		assertThat(r.statusCode()).isEqualTo(200);
		return JsonPath.read(r.body(), "$.access_token");
	}

	private HttpResponse<String> admin(String method, String path, String json) throws Exception {
		var b = HttpRequest.newBuilder(URI.create(base() + "/admin/realms/afya" + path)).header("Authorization", "Bearer " + adminToken())
				.header("Content-Type", "application/json").timeout(Duration.ofSeconds(30));
		b = json == null ? b.method(method, HttpRequest.BodyPublishers.noBody()) : b.method(method, HttpRequest.BodyPublishers.ofString(json));
		return HTTP.send(b.build(), HttpResponse.BodyHandlers.ofString());
	}

	private String keycloakUserId(String phone) throws Exception {
		List<String> ids = JsonPath.read(admin("GET", "/users?username=" + phone.substring(1) + "&exact=true", null).body(), "$[*].id");
		assertThat(ids).hasSize(1);
		return ids.get(0);
	}

	@Test
	void aPatientSignsInWithACode_getsPatientTokens_andRefreshWorks() throws Exception {
		String phone = phone();
		UUID id = askOk(phone);
		HttpResponse<String> ok = phoneSignIn(id, codeSentTo(phone));
		assertThat(ok.statusCode()).as(ok.body()).isEqualTo(200);
		String access = JsonPath.read(ok.body(), "$.access_token");
		String claims = claims(access);
		assertThat(claims).contains("afya-api");
		assertThat(JsonPath.<List<String>>read(claims, "$.realm_access.roles")).contains("patient").doesNotContain("platform_admin", "professional");
		assertThat(JsonPath.<String>read(claims, "$.azp")).isEqualTo("afya-mobile");
		assertThat(JsonPath.<Integer>read(ok.body(), "$.expires_in")).isLessThanOrEqualTo(300);
		assertThat(ok.body()).doesNotContain(phone.substring(4)); // the number is not in the response
		// The same code again, and the refresh token.
		assertThat(phoneSignIn(id, codeSentTo(phone)).statusCode()).isEqualTo(401);
		HttpResponse<String> refreshed = form(base() + "/realms/afya/protocol/openid-connect/token",
				Map.of("client_id", "afya-mobile", "grant_type", "refresh_token", "refresh_token", JsonPath.read(ok.body(), "$.refresh_token")));
		assertThat(refreshed.statusCode()).as(refreshed.body()).isEqualTo(200);
		// A second sign-in for the same number reaches the same account, not a new one.
		ageChallenges(phone, "2 minutes");
		UUID again = askOk(phone);
		assertThat(phoneSignIn(again, codeSentTo(phone)).statusCode()).isEqualTo(200);
		assertThat(keycloakUserId(phone)).isNotBlank();
	}

	@Test
	void wrongMalformedAndUnknownCodesAreAllRefused_withOneAnswer() throws Exception {
		String phone = phone();
		UUID id = askOk(phone);
		String code = codeSentTo(phone);
		HttpResponse<String> wrong = phoneSignIn(id, wrongCode(code));
		HttpResponse<String> unknown = phoneSignIn(UUID.randomUUID(), code);
		assertThat(wrong.statusCode()).isEqualTo(401);
		assertThat(unknown.statusCode()).isEqualTo(401);
		assertThat(JsonPath.<String>read(wrong.body(), "$.error")).isEqualTo("invalid_grant");
		assertThat(JsonPath.<String>read(unknown.body(), "$.error")).isEqualTo("invalid_grant");
		assertThat(wrong.body()).isEqualTo(unknown.body());
		HttpResponse<String> shape = form(base() + "/realms/afya/protocol/openid-connect/token", Map.of("client_id", "afya-mobile",
				"grant_type", "password", "scope", "openid", "otp_challenge", "not-a-uuid", "otp_code", "12"));
		assertThat(shape.statusCode()).isIn(400, 401);
		assertThat(shape.body()).doesNotContain("access_token");
	}

	@Test
	void aPasswordIsNeverEnoughOnTheMobileClient_andOtherClientsHaveNoDirectGrant() throws Exception {
		HttpResponse<String> password = form(base() + "/realms/afya/protocol/openid-connect/token", Map.of("client_id", "afya-mobile",
				"grant_type", "password", "scope", "openid", "username", "anyone", "password", "any-password-123"));
		assertThat(password.statusCode()).isIn(400, 401);
		assertThat(password.body()).doesNotContain("access_token");
		for (String client : new String[] { "admin-portal", "provider-portal", "support-portal", "compliance-portal", "facility-portal" }) {
			String phone = phone();
			UUID id = askOk(phone);
			HttpResponse<String> r = form(base() + "/realms/afya/protocol/openid-connect/token", Map.of("client_id", client, "grant_type", "password",
					"scope", "openid", "otp_challenge", id.toString(), "otp_code", codeSentTo(phone)));
			assertThat(r.statusCode()).as(client).isIn(400, 401);
			assertThat(r.body()).as(client).doesNotContain("access_token");
			// The code was not spent by the refused client: the mobile client can still use it.
			assertThat(phoneSignIn(id, codeSentTo(phone)).statusCode()).as(client + " then mobile").isEqualTo(200);
		}
	}

	@Test
	void anAccountWithAStaffRoleOrDisabledCannotSignInByPhone() throws Exception {
		String phone = phone();
		UUID first = askOk(phone);
		assertThat(phoneSignIn(first, codeSentTo(phone)).statusCode()).isEqualTo(200); // creates the account
		String userId = keycloakUserId(phone);
		// Give it a staff role: the next code is refused.
		String role = JsonPath.read(admin("GET", "/roles/professional", null).body(), "$.id");
		assertThat(admin("POST", "/users/" + userId + "/role-mappings/realm", "[{\"id\":\"" + role + "\",\"name\":\"professional\"}]").statusCode())
				.isEqualTo(204);
		ageChallenges(phone, "2 minutes");
		UUID second = askOk(phone);
		HttpResponse<String> refused = phoneSignIn(second, codeSentTo(phone));
		assertThat(refused.statusCode()).isEqualTo(401);
		assertThat(refused.body()).doesNotContain("access_token");
		// Take the role away and disable the account: still refused.
		assertThat(admin("DELETE", "/users/" + userId + "/role-mappings/realm", "[{\"id\":\"" + role + "\",\"name\":\"professional\"}]").statusCode())
				.isEqualTo(204);
		assertThat(admin("PUT", "/users/" + userId, "{\"enabled\":false}").statusCode()).isEqualTo(204);
		ageChallenges(phone, "2 minutes");
		UUID third = askOk(phone);
		assertThat(phoneSignIn(third, codeSentTo(phone)).statusCode()).isEqualTo(401);
	}

	@Test
	void aLockedChallengeGivesNoTokens() throws Exception {
		String phone = phone();
		UUID id = askOk(phone);
		String code = codeSentTo(phone);
		jdbc.update("update identity.otp_challenges set state = 'LOCKED' where id = ?", id);
		HttpResponse<String> r = phoneSignIn(id, code);
		assertThat(r.statusCode()).isEqualTo(401);
		assertThat(r.body()).doesNotContain("access_token");
	}
}
