package tz.healthcare.shared.security;

import static org.mockito.ArgumentMatchers.anyInt;
import static org.mockito.ArgumentMatchers.anyString;
import static org.mockito.Mockito.when;
import static org.springframework.test.web.servlet.request.MockMvcRequestBuilders.get;
import static org.springframework.test.web.servlet.result.MockMvcResultMatchers.status;

import java.net.InetAddress;
import java.net.InetSocketAddress;
import java.nio.charset.StandardCharsets;
import java.security.KeyPair;
import java.security.KeyPairGenerator;
import java.security.interfaces.RSAPublicKey;
import java.time.Instant;
import java.util.Base64;
import java.util.Date;
import java.util.List;
import java.util.UUID;
import java.util.function.Consumer;

import org.junit.jupiter.api.AfterAll;
import org.junit.jupiter.api.BeforeEach;
import org.junit.jupiter.api.Test;
import org.springframework.beans.factory.annotation.Autowired;
import org.springframework.boot.webmvc.test.autoconfigure.WebMvcTest;
import org.springframework.context.annotation.Import;
import org.springframework.http.HttpHeaders;
import org.springframework.test.context.ActiveProfiles;
import org.springframework.test.context.DynamicPropertyRegistry;
import org.springframework.test.context.DynamicPropertySource;
import org.springframework.test.context.bean.override.mockito.MockitoBean;
import org.springframework.test.web.servlet.MockMvc;

import com.nimbusds.jose.JWSAlgorithm;
import com.nimbusds.jose.JWSHeader;
import com.nimbusds.jose.crypto.MACSigner;
import com.nimbusds.jose.crypto.RSASSASigner;
import com.nimbusds.jose.jwk.JWKSet;
import com.nimbusds.jose.jwk.RSAKey;
import com.nimbusds.jwt.JWTClaimsSet;
import com.nimbusds.jwt.PlainJWT;
import com.nimbusds.jwt.SignedJWT;
import com.sun.net.httpserver.HttpServer;

import tz.healthcare.shared.api.SystemController;
import tz.healthcare.shared.audit.AuditRecorder;
import tz.healthcare.shared.error.GlobalExceptionHandler;
import tz.healthcare.shared.web.RateLimiter;

/**
 * Proves the token rules of HCP-ARCH-003 section 31.3 with the application's real decoder wiring (no mocks):
 * the API accepts a token only when signature, issuer, audience, expiry, not-before and the required claims
 * are all valid. A local OpenID provider serves the discovery document and the signing keys.
 */
@WebMvcTest(controllers = SystemController.class)
@Import({ SecurityConfig.class, GlobalExceptionHandler.class })
@ActiveProfiles("test")
class JwtValidationTest {

	private static final String AUDIENCE = "afya-api";
	private static final KeyPair TRUSTED = generateKey();
	private static final KeyPair ATTACKER = generateKey();
	private static final String KEY_ID = "test-key-1";
	private static final HttpServer PROVIDER = startProvider();
	private static final String ISSUER = "http://127.0.0.1:" + PROVIDER.getAddress().getPort() + "/realms/afya";

	@DynamicPropertySource
	static void provider(DynamicPropertyRegistry registry) {
		registry.add("spring.security.oauth2.resourceserver.jwt.issuer-uri", () -> ISSUER);
		registry.add("spring.security.oauth2.resourceserver.jwt.audiences", () -> AUDIENCE);
	}

	@AfterAll
	static void stopProvider() {
		PROVIDER.stop(0);
	}

	@Autowired
	MockMvc mvc;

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

	// ---- accepted ----

	@Test
	void validToken_isAccepted() throws Exception {
		expect(200, token(c -> { }));
	}

	@Test
	void validToken_withSeveralAudiencesIncludingOurs_isAccepted() throws Exception {
		expect(200, token(c -> c.audience(List.of("account", AUDIENCE))));
	}

	// ---- claims ----

	@Test
	void expiredToken_isRejected() throws Exception {
		expect(401, token(c -> c.issueTime(ago(20)).expirationTime(ago(10))));
	}

	@Test
	void tokenNotYetValid_isRejected() throws Exception {
		expect(401, token(c -> c.notBeforeTime(Date.from(Instant.now().plusSeconds(600)))));
	}

	@Test
	void wrongIssuer_isRejected() throws Exception {
		expect(401, token(c -> c.issuer("http://evil.example.test/realms/afya")));
	}

	@Test
	void wrongAudience_isRejected() throws Exception {
		expect(401, token(c -> c.audience("another-api")));
	}

	@Test
	void missingAudience_isRejected() throws Exception {
		expect(401, token(c -> c.audience((String) null)));
	}

	@Test
	void missingExpiry_isRejected() throws Exception {
		expect(401, token(c -> c.expirationTime(null)));
	}

	@Test
	void missingSubject_isRejected() throws Exception {
		expect(401, token(c -> c.subject(null)));
	}

	@Test
	void missingIssuedAt_cannotBeUsedToSidestepTheLifetimeLimit() throws Exception {
		// The resource server derives a missing "iat" from "exp", so the limit must not depend on it.
		expect(401, token(c -> c.issueTime(null).expirationTime(Date.from(Instant.now().plusSeconds(24 * 3600)))));
	}

	@Test
	void tokenValidForTooLong_isRejected() throws Exception {
		expect(401, token(c -> c.expirationTime(Date.from(Instant.now().plusSeconds(24 * 3600)))));
	}

	// ---- signature and algorithm attacks ----

	@Test
	void tamperedPayload_isRejected() throws Exception {
		String[] parts = token(c -> { }).split("\\.");
		String forgedPayload = b64(("{\"iss\":\"" + ISSUER + "\",\"sub\":\"someone-else\",\"aud\":\"" + AUDIENCE
				+ "\",\"iat\":" + Instant.now().getEpochSecond() + ",\"exp\":" + (Instant.now().getEpochSecond() + 300) + "}"));
		expect(401, parts[0] + "." + forgedPayload + "." + parts[2]);
	}

	@Test
	void tokenSignedWithAnotherKey_isRejectedEvenWithTheTrustedKeyId() throws Exception {
		expect(401, sign(ATTACKER, KEY_ID, JWSAlgorithm.RS256, validClaims()));
	}

	@Test
	void tokenWithUnknownKeyId_isRejected() throws Exception {
		expect(401, sign(ATTACKER, "unknown-key", JWSAlgorithm.RS256, validClaims()));
	}

	@Test
	void unsignedToken_algNone_isRejected() throws Exception {
		expect(401, new PlainJWT(validClaims().build()).serialize());
	}

	@Test
	void hmacTokenSignedWithThePublicKeyAsSecret_isRejected() throws Exception {
		byte[] publicKeyBytes = ((RSAPublicKey) TRUSTED.getPublic()).getEncoded();
		byte[] secret = java.util.Arrays.copyOf(publicKeyBytes, 64);
		SignedJWT jwt = new SignedJWT(new JWSHeader.Builder(JWSAlgorithm.HS256).keyID(KEY_ID).build(),
				validClaims().build());
		jwt.sign(new MACSigner(secret));
		expect(401, jwt.serialize());
	}

	// ---- malformed requests ----

	@Test
	void malformedToken_isRejected() throws Exception {
		expect(401, "not-a-jwt");
		expect(401, "only.two");
		expect(401, "");
	}

	@Test
	void tokenInQueryString_isIgnored() throws Exception {
		mvc.perform(get("/api/v1/system/ping").queryParam("access_token", token(c -> { })))
				.andExpect(status().isUnauthorized());
	}

	@Test
	void basicAuthentication_isRejected() throws Exception {
		mvc.perform(get("/api/v1/system/ping").header(HttpHeaders.AUTHORIZATION, "Basic dXNlcjpwYXNz"))
				.andExpect(status().isUnauthorized());
	}

	// ---- helpers ----

	private void expect(int status, String token) throws Exception {
		mvc.perform(get("/api/v1/system/ping").header(HttpHeaders.AUTHORIZATION, "Bearer " + token))
				.andExpect(status().is(status));
	}

	private static String token(Consumer<JWTClaimsSet.Builder> customise) throws Exception {
		JWTClaimsSet.Builder claims = validClaims();
		customise.accept(claims);
		return sign(TRUSTED, KEY_ID, JWSAlgorithm.RS256, claims);
	}

	private static JWTClaimsSet.Builder validClaims() {
		Instant now = Instant.now();
		return new JWTClaimsSet.Builder().issuer(ISSUER).subject(UUID.randomUUID().toString()).audience(AUDIENCE)
				.issueTime(Date.from(now)).expirationTime(Date.from(now.plusSeconds(300)))
				.jwtID(UUID.randomUUID().toString());
	}

	private static Date ago(int minutes) {
		return Date.from(Instant.now().minusSeconds(minutes * 60L));
	}

	private static String sign(KeyPair key, String keyId, JWSAlgorithm alg, JWTClaimsSet.Builder claims)
			throws Exception {
		SignedJWT jwt = new SignedJWT(new JWSHeader.Builder(alg).keyID(keyId).build(), claims.build());
		jwt.sign(new RSASSASigner(key.getPrivate()));
		return jwt.serialize();
	}

	private static String b64(String json) {
		return Base64.getUrlEncoder().withoutPadding().encodeToString(json.getBytes(StandardCharsets.UTF_8));
	}

	private static KeyPair generateKey() {
		try {
			KeyPairGenerator generator = KeyPairGenerator.getInstance("RSA");
			generator.initialize(2048);
			return generator.generateKeyPair();
		}
		catch (Exception e) {
			throw new IllegalStateException(e);
		}
	}

	/** A minimal OpenID provider on loopback: discovery document and the public signing key. */
	private static HttpServer startProvider() {
		try {
			HttpServer server = HttpServer.create(new InetSocketAddress(InetAddress.getLoopbackAddress(), 0), 0);
			int port = server.getAddress().getPort();
			String issuer = "http://127.0.0.1:" + port + "/realms/afya";
			String jwks = new JWKSet(new RSAKey.Builder((RSAPublicKey) TRUSTED.getPublic()).keyID(KEY_ID)
					.algorithm(JWSAlgorithm.RS256).build()).toString();
			String discovery = "{\"issuer\":\"" + issuer + "\",\"jwks_uri\":\"" + issuer
					+ "/protocol/openid-connect/certs\",\"subject_types_supported\":[\"public\"],"
					+ "\"id_token_signing_alg_values_supported\":[\"RS256\"]}";
			server.createContext("/realms/afya/.well-known/openid-configuration", ex -> respond(ex, discovery));
			server.createContext("/realms/afya/protocol/openid-connect/certs", ex -> respond(ex, jwks));
			server.start();
			return server;
		}
		catch (Exception e) {
			throw new IllegalStateException(e);
		}
	}

	private static void respond(com.sun.net.httpserver.HttpExchange exchange, String body) throws java.io.IOException {
		byte[] bytes = body.getBytes(StandardCharsets.UTF_8);
		exchange.getResponseHeaders().add("Content-Type", "application/json");
		exchange.sendResponseHeaders(200, bytes.length);
		exchange.getResponseBody().write(bytes);
		exchange.close();
	}

}
