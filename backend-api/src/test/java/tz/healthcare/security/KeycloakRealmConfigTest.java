package tz.healthcare.security;

import static org.assertj.core.api.Assertions.assertThat;

import java.io.IOException;
import java.nio.file.Files;
import java.nio.file.Path;

import org.junit.jupiter.api.Test;
import tools.jackson.databind.JsonNode;
import tools.jackson.databind.ObjectMapper;

/**
 * The Keycloak realm file is reviewed as code (HCP-ARCH-003 section 31.3). These checks protect what the backend
 * relies on and what the clients must not be allowed to do. The first one exists because a live sign-in showed
 * access tokens without a subject: the clients did not list Keycloak's {@code basic} scope, which supplies {@code sub},
 * and the backend rightly refuses a token with no subject.
 */
class KeycloakRealmConfigTest {
	/** The flow is bound by id: an import cannot resolve a binding by alias. */
	private static final String PHONE_FLOW_ID = "b4d1c6a2-3f7e-4a58-9d0b-6c2e8f1a7d35";


	private static final Path REALM = Path.of("..", "infrastructure", "keycloak", "realm-config", "afya-realm.json");

	private static JsonNode realm() throws IOException {
		return new ObjectMapper().readTree(Files.readString(REALM));
	}

	@Test
	void everyClient_getsTheBasicScope_soAccessTokensCarryASubject() throws IOException {
		for (JsonNode client : realm().get("clients")) {
			assertThat(texts(client.get("defaultClientScopes"))).as(client.get("clientId").asString())
					.contains("basic");
		}
	}

	@Test
	void everyClient_isAPublicPkceClient_withNoSecretAndNoImplicitFlow_andNoDirectGrantExceptPhoneSignIn() throws IOException {
		JsonNode clients = realm().get("clients");
		assertThat(clients.size()).isGreaterThanOrEqualTo(6);
		for (JsonNode client : clients) {
			String id = client.get("clientId").asString();
			assertThat(client.get("publicClient").asBoolean()).as(id + " public").isTrue();
			assertThat(client.has("secret")).as(id + " has no secret").isFalse();
			assertThat(client.get("standardFlowEnabled").asBoolean()).as(id + " code flow").isTrue();
			assertThat(client.get("implicitFlowEnabled").asBoolean()).as(id + " implicit").isFalse();
			// The direct grant is on only for the mobile client, and only through the phone-code flow (never a password):
			// docs/security/OTP_LOGIN_THREAT_MODEL.md O8.
			boolean phoneSignIn = id.equals("afya-mobile");
			assertThat(client.get("directAccessGrantsEnabled").asBoolean()).as(id + " direct grant").isEqualTo(phoneSignIn);
			if (phoneSignIn) {
				assertThat(client.get("authenticationFlowBindingOverrides").get("direct_grant").asString()).as(id + " direct grant flow")
						.isEqualTo(PHONE_FLOW_ID);
			}
			assertThat(client.get("attributes").get("pkce.code.challenge.method").asString()).as(id + " PKCE")
					.isEqualTo("S256");
		}
	}

	@Test
	void everyClient_getsTheApiAudience_andOnlyExactRedirectOrigins() throws IOException {
		for (JsonNode client : realm().get("clients")) {
			String id = client.get("clientId").asString();
			boolean audience = false;
			for (JsonNode mapper : client.get("protocolMappers")) {
				audience |= "afya-api".equals(mapper.get("config").get("included.custom.audience").asString());
			}
			assertThat(audience).as(id + " audience mapper").isTrue();
			for (JsonNode uri : client.get("redirectUris")) {
				assertThat(uri.asString()).as(id + " redirect URI").doesNotStartWith("*").isNotEqualTo("/*");
			}
			for (JsonNode origin : client.get("webOrigins")) {
				assertThat(origin.asString()).as(id + " web origin").isNotEqualTo("*");
			}
		}
	}

	@Test
	void theRealm_protectsAgainstBruteForce_andKeepsAccessTokensShort() throws IOException {
		JsonNode realm = realm();
		assertThat(realm.get("bruteForceProtected").asBoolean()).isTrue();
		assertThat(realm.get("revokeRefreshToken").asBoolean()).isTrue();
		assertThat(realm.get("accessTokenLifespan").asInt()).isLessThanOrEqualTo(900);
		assertThat(realm.get("registrationAllowed").asBoolean()).isFalse();
	}

	@Test
	void theBrowserFlow_asksForALevelTwoOneTimeCode_forTheFivePortals_andNotForTheMobileApp() throws IOException {
		JsonNode realm = realm();
		String top = realm.get("browserFlow").asString();
		assertThat(top).isEqualTo("browser-mfa-stepup");

		// The flow is defined, its level-2 branch requires the OTP form, and nothing in it is optional.
		java.util.Map<String, JsonNode> flows = new java.util.HashMap<>();
		realm.get("authenticationFlows").forEach(f -> flows.put(f.get("alias").asString(), f));
		assertThat(flows).containsKey(top);
		JsonNode level2 = flows.get(top + " level 2");
		java.util.Map<String, String> level2Requirement = new java.util.HashMap<>();
		level2.get("authenticationExecutions")
				.forEach(e -> level2Requirement.put(e.get("authenticator").asString(), e.get("requirement").asString()));
		assertThat(level2Requirement).containsEntry("auth-otp-form", "REQUIRED")
				.containsEntry("conditional-level-of-authentication", "REQUIRED");

		java.util.Map<String, String> levels = new java.util.HashMap<>();
		realm.get("authenticatorConfig").forEach(c -> levels.put(c.get("alias").asString(),
				c.get("config").get("loa-condition-level").asString()));
		assertThat(levels).containsEntry("loa1", "1").containsEntry("loa2", "2");

		int portals = 0;
		for (JsonNode client : realm.get("clients")) {
			String id = client.get("clientId").asString();
			JsonNode level = client.get("attributes").get("default.acr.values");
			if (id.endsWith("-portal")) {
				portals++;
				assertThat(level == null ? null : level.asString()).as(id + " default level").isEqualTo("2");
			}
			else {
				assertThat(level).as(id + " (patients and the mobile app) is not forced to level 2").isNull();
			}
		}
		assertThat(portals).isEqualTo(5);
	}

	@Test
	void theOneTimeCodePolicy_isSixDigitTotp_thirtySeconds_neverReusable_withOneStepOfTolerance() throws IOException {
		JsonNode realm = realm();
		assertThat(realm.get("otpPolicyType").asString()).isEqualTo("totp");
		assertThat(realm.get("otpPolicyDigits").asInt()).isEqualTo(6);
		assertThat(realm.get("otpPolicyPeriod").asInt()).isEqualTo(30);
		assertThat(realm.get("otpPolicyLookAheadWindow").asInt()).isLessThanOrEqualTo(1);
		assertThat(realm.get("otpPolicyCodeReusable").asBoolean()).isFalse();
	}

	private static java.util.List<String> texts(JsonNode array) {
		java.util.List<String> out = new java.util.ArrayList<>();
		array.forEach(n -> out.add(n.asString()));
		return out;
	}

	@Test
	void thePhoneSignInFlow_hasOnlyTheCodeCheck_noPasswordStep() throws IOException {
		JsonNode flows = realm().get("authenticationFlows");
		JsonNode phone = null;
		for (JsonNode flow : flows) {
			if ("afya-phone-otp-direct-grant".equals(flow.get("alias").asString())) {
				phone = flow;
			}
		}
		assertThat(phone).as("phone sign-in flow").isNotNull();
		assertThat(phone.get("id").asString()).isEqualTo(PHONE_FLOW_ID);
		assertThat(phone.get("authenticationExecutions").size()).isEqualTo(1);
		JsonNode only = phone.get("authenticationExecutions").get(0);
		assertThat(only.get("authenticator").asString()).isEqualTo("afya-phone-otp-direct-grant");
		assertThat(only.get("requirement").asString()).isEqualTo("REQUIRED");
	}

	@Test
	void theUserProfile_doesNotDemandNamesOrEmail_andOnlyAnAdministratorEditsTheNumber() throws IOException {
		// A patient who signs in by phone has no name or email, and a required field would stop the sign-in (O7).
		String config = realm().get("components").get("org.keycloak.userprofile.UserProfileProvider").get(0).get("config")
				.get("kc.user.profile.config").get(0).asString();
		assertThat(config).doesNotContain("\"required\"").doesNotContain("unmanagedAttributePolicy");
		assertThat(config).contains("\"name\":\"phoneNumber\"")
				.contains("\"permissions\":{\"view\":[\"admin\",\"user\"],\"edit\":[\"admin\"]}");
	}
}
