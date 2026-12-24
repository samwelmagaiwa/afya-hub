package tz.healthcare.keycloak;

import java.io.IOException;
import java.net.URI;
import java.net.http.HttpClient;
import java.net.http.HttpRequest;
import java.net.http.HttpResponse;
import java.time.Duration;
import java.util.List;
import java.util.Map;
import java.util.UUID;
import java.util.regex.Pattern;

import org.jboss.logging.Logger;
import org.keycloak.Config;
import org.keycloak.authentication.AuthenticationFlowContext;
import org.keycloak.authentication.AuthenticationFlowError;
import org.keycloak.authentication.authenticators.directgrant.AbstractDirectGrantAuthenticator;
import org.keycloak.models.AuthenticationExecutionModel.Requirement;
import org.keycloak.models.KeycloakSession;
import org.keycloak.models.RealmModel;
import org.keycloak.models.RoleModel;
import org.keycloak.models.UserModel;
import org.keycloak.provider.ProviderConfigProperty;
import org.keycloak.util.JsonSerialization;

import jakarta.ws.rs.core.MultivaluedMap;
import jakarta.ws.rs.core.Response;

/**
 * Signs a patient in with a phone number and a one-time code (docs/security/OTP_LOGIN_THREAT_MODEL.md). It sits alone in a
 * direct-grant flow that only the mobile client uses. The form carries {@code otp_challenge} and {@code otp_code}; the code is
 * checked by the Afya Hub API (which holds the limits and the audit trail), never here. A valid code finds or creates the user
 * for that phone number. An account that holds any role other than {@code patient}, or that is disabled, is refused, so staff
 * can only sign in through the browser flow with a second factor. Every failure gives the same answer.
 *
 * <p>Configuration comes from the environment: {@code AFYA_OTP_BACKEND_URL} and {@code AFYA_OTP_INTERNAL_KEY}. If either is
 * missing the authenticator refuses everyone.
 */
public class PhoneOtpAuthenticator extends AbstractDirectGrantAuthenticator {

	public static final String PROVIDER_ID = "afya-phone-otp-direct-grant";

	static final String ATTRIBUTE = "phoneNumber";
	static final List<String> STAFF_ROLES = List.of("professional", "facility_admin", "platform_admin", "support_agent",
			"compliance_officer");

	private static final Logger LOG = Logger.getLogger(PhoneOtpAuthenticator.class);
	private static final Pattern CODE = Pattern.compile("^[0-9]{6}$");
	private static final Pattern PHONE = Pattern.compile("^\\+255[67][0-9]{8}$");
	private static final Requirement[] REQUIREMENTS = { Requirement.REQUIRED };

	private final OtpBackend backend;

	public PhoneOtpAuthenticator() {
		this(OtpBackend.fromEnvironment());
	}

	PhoneOtpAuthenticator(OtpBackend backend) {
		this.backend = backend;
	}

	@Override
	public void authenticate(AuthenticationFlowContext context) {
		MultivaluedMap<String, String> form = context.getHttpRequest().getDecodedFormParameters();
		String challenge = form.getFirst("otp_challenge");
		String code = form.getFirst("otp_code");
		UUID challengeId = parse(challenge);
		if (challengeId == null || code == null || !CODE.matcher(code).matches()) {
			refuse(context, "invalid_request", "malformed request");
			return;
		}
		String phone = backend.verify(challengeId, code);
		if (phone == null || !PHONE.matcher(phone).matches()) {
			refuse(context, "invalid_grant", "the API did not accept the code");
			return;
		}
		UserModel user = findOrCreate(context.getSession(), context.getRealm(), phone);
		if (user == null || !user.isEnabled() || !isPatientOnly(context.getRealm(), user)) {
			refuse(context, "invalid_grant", user == null ? "no account could be used for the number" : !user.isEnabled() ? "the account is disabled"
					: "the account does not hold only the patient role");
			return;
		}
		context.getEvent().user(user);
		context.setUser(user);
		context.success();
	}

	/** The reason goes to the server log only (never the number or the code); the caller always gets the same answer. */
	private void refuse(AuthenticationFlowContext context, String error, String reason) {
		LOG.warnf("Phone sign-in refused: %s", reason);
		context.getEvent().error("invalid_user_credentials");
		context.failure(AuthenticationFlowError.INVALID_CREDENTIALS,
				errorResponse(Response.Status.UNAUTHORIZED.getStatusCode(), error, "Invalid code"));
	}

	private static UUID parse(String value) {
		try {
			return value == null ? null : UUID.fromString(value);
		}
		catch (IllegalArgumentException ex) {
			return null;
		}
	}

	/**
	 * The account of a number is the one whose username is its digits. The username is unique and the realm does not let a
	 * person change it or register one, so nobody can point someone else's number at their own account, which an editable
	 * attribute would allow. The {@code phoneNumber} attribute is written for information and never used to find anyone.
	 */
	static UserModel findOrCreate(KeycloakSession session, RealmModel realm, String phone) {
		String username = phone.substring(1);
		UserModel found = session.users().getUserByUsername(realm, username);
		if (found != null) {
			return found;
		}
		RoleModel patient = realm.getRole("patient");
		if (patient == null) {
			return null;
		}
		try {
			UserModel created = session.users().addUser(realm, username);
			created.setEnabled(true);
			created.setSingleAttribute(ATTRIBUTE, phone);
			// Granted explicitly: the account must hold the role whatever the realm's default roles are.
			created.grantRole(patient);
			return created;
		}
		catch (RuntimeException failed) {
			// For example two first sign-ins for one number at once. The person asks for a new code and tries again.
			LOG.warnf("Creating the account failed (%s)", failed.getClass().getName());
			return null;
		}
	}

	static boolean isPatientOnly(RealmModel realm, UserModel user) {
		for (String name : STAFF_ROLES) {
			RoleModel role = realm.getRole(name);
			if (role != null && user.hasRole(role)) {
				return false;
			}
		}
		RoleModel patient = realm.getRole("patient");
		return patient != null && user.hasRole(patient);
	}

	@Override
	public boolean requiresUser() {
		return false;
	}

	@Override
	public boolean configuredFor(KeycloakSession session, RealmModel realm, UserModel user) {
		return true;
	}

	@Override
	public void setRequiredActions(KeycloakSession session, RealmModel realm, UserModel user) {
	}

	@Override
	public boolean isUserSetupAllowed() {
		return false;
	}

	@Override
	public String getDisplayType() {
		return "Afya Hub phone number and one-time code";
	}

	@Override
	public String getReferenceCategory() {
		return "phone-otp";
	}

	@Override
	public boolean isConfigurable() {
		return false;
	}

	@Override
	public Requirement[] getRequirementChoices() {
		return REQUIREMENTS;
	}

	@Override
	public String getHelpText() {
		return "Checks a one-time code with the Afya Hub API and signs the patient in (direct grant only).";
	}

	@Override
	public List<ProviderConfigProperty> getConfigProperties() {
		return List.of();
	}

	@Override
	public String getId() {
		return PROVIDER_ID;
	}

	@Override
	public void init(Config.Scope config) {
		if (!OtpBackend.fromEnvironment().configured()) {
			LOG.warn("Phone sign-in is not configured (AFYA_OTP_BACKEND_URL / AFYA_OTP_INTERNAL_KEY): every attempt will be refused");
		}
	}

	/** Asks the API to check a code. Anything but a clean success is "no". */
	interface OtpBackend {

		String verify(UUID challengeId, String code);

		boolean configured();

		static OtpBackend none() {
			return new OtpBackend() {
				@Override
				public String verify(UUID challengeId, String code) {
					return null;
				}

				@Override
				public boolean configured() {
					return false;
				}
			};
		}

		static OtpBackend fromEnvironment() {
			String base = System.getenv("AFYA_OTP_BACKEND_URL");
			String key = System.getenv("AFYA_OTP_INTERNAL_KEY");
			if (base == null || key == null || key.length() < 32) {
				return none();
			}
			URI uri;
			try {
				uri = URI.create(base.replaceAll("/+$", "") + "/api/v1/internal/auth/otp/verify");
			}
			catch (IllegalArgumentException ex) {
				return none();
			}
			if (!"http".equals(uri.getScheme()) && !"https".equals(uri.getScheme())) {
				return none();
			}
			HttpClient client = HttpClient.newBuilder().connectTimeout(Duration.ofSeconds(2))
					.followRedirects(HttpClient.Redirect.NEVER).build();
			return new OtpBackend() {
				@Override
				public String verify(UUID challengeId, String code) {
					try {
						String json = JsonSerialization.writeValueAsString(Map.of("challengeId", challengeId.toString(), "code", code));
						HttpRequest request = HttpRequest.newBuilder(uri).timeout(Duration.ofSeconds(3))
								.header("Content-Type", "application/json").header("X-Afya-Internal-Key", key)
								.POST(HttpRequest.BodyPublishers.ofString(json)).build();
						HttpResponse<String> response = client.send(request, HttpResponse.BodyHandlers.ofString());
						if (response.statusCode() != 200) {
							LOG.warnf("The API answered %d to a sign-in code check", response.statusCode());
							return null;
						}
						Object phone = JsonSerialization.readValue(response.body(), Map.class).get("phoneNumber");
						return phone instanceof String s ? s : null;
					}
					catch (IOException ex) {
						LOG.warn("The sign-in code check could not be completed");
						return null;
					}
					catch (InterruptedException ex) {
						Thread.currentThread().interrupt();
						return null;
					}
				}

				@Override
				public boolean configured() {
					return true;
				}
			};
		}
	}
}
