package tz.healthcare.shared.security;

import java.util.List;

import org.springframework.boot.context.properties.EnableConfigurationProperties;
import org.springframework.context.annotation.Bean;
import org.springframework.context.annotation.Configuration;
import org.springframework.http.HttpHeaders;
import org.springframework.http.HttpMethod;
import org.springframework.security.config.annotation.method.configuration.EnableMethodSecurity;
import org.springframework.security.config.annotation.web.builders.HttpSecurity;
import org.springframework.security.config.annotation.web.configuration.EnableWebSecurity;
import org.springframework.security.config.annotation.web.configurers.AbstractHttpConfigurer;
import org.springframework.security.config.annotation.web.configurers.HeadersConfigurer;
import org.springframework.security.config.http.SessionCreationPolicy;
import org.springframework.security.oauth2.core.OAuth2TokenValidator;
import org.springframework.security.oauth2.jwt.Jwt;
import org.springframework.security.oauth2.server.resource.web.authentication.BearerTokenAuthenticationFilter;
import org.springframework.security.oauth2.server.resource.web.BearerTokenResolver;
import org.springframework.security.oauth2.server.resource.web.DefaultBearerTokenResolver;
import org.springframework.security.web.SecurityFilterChain;
import org.springframework.security.web.header.writers.ReferrerPolicyHeaderWriter.ReferrerPolicy;
import org.springframework.web.cors.CorsConfiguration;
import org.springframework.web.cors.CorsConfigurationSource;
import org.springframework.web.cors.UrlBasedCorsConfigurationSource;

import tz.healthcare.shared.audit.AuditRecorder;
import tz.healthcare.shared.web.RateLimitFilter;
import tz.healthcare.shared.web.RateLimitProperties;
import tz.healthcare.shared.web.RateLimiter;

/**
 * Baseline API security: stateless bearer-token authentication, deny by default, strict CORS and
 * security headers. Token validation (signature, issuer, audience, expiry, not-before, required claims) is
 * performed by the resource server using the {@code spring.security.oauth2.resourceserver.jwt.*} settings.
 *
 * <p>After a token is valid, the caller's account and roles are read from the platform database
 * ({@link ActorJwtConverter}); token role claims are ignored. Authorization beyond "authenticated" is decided by
 * each module with method security (RBAC) and its own resource checks (ABAC). See HCP-ARCH-003 sections 12 and 31.
 */
@Configuration
@EnableWebSecurity
@EnableMethodSecurity
@EnableConfigurationProperties({ SecurityProperties.class, RateLimitProperties.class })
public class SecurityConfig {

	@Bean
	SecurityFilterChain apiSecurityFilterChain(HttpSecurity http, CorsConfigurationSource corsSource,
			ActorDirectory actors, AuditRecorder audit, RateLimiter limiter, RateLimitProperties limits,
			SecurityProperties properties,
			@org.springframework.beans.factory.annotation.Qualifier("requestMappingHandlerMapping") org.springframework.beans.factory.ObjectProvider<org.springframework.web.servlet.mvc.method.annotation.RequestMappingHandlerMapping> mappings)
			throws Exception {
		http
				// The API is stateless and uses bearer tokens in the Authorization header, not cookies,
				// so there is no ambient credential for CSRF to abuse.
				.csrf(AbstractHttpConfigurer::disable)
				.cors(cors -> cors.configurationSource(corsSource))
				.sessionManagement(s -> s.sessionCreationPolicy(SessionCreationPolicy.STATELESS))
				.authorizeHttpRequests(auth -> auth
						// Liveness and readiness probes only. No other actuator endpoint is exposed.
						.requestMatchers("/actuator/health/**", "/actuator/health").permitAll()
						// Emergency guidance needs no account and no payment (HCP-CLIN-002 section 9).
						.requestMatchers(HttpMethod.GET, "/api/v1/public/emergency-guidance").permitAll()
						// The payment provider's callbacks have no account: each is authenticated by its signature, which the
						// handler checks before reading the body (docs/security/PHASE5A_THREAT_MODEL.md D6).
						.requestMatchers(HttpMethod.POST, "/api/v1/webhooks/payments/*").permitAll()
						// Asking for a sign-in code: the caller has no account yet, so no token. The route is limited by number,
						// device and source address (docs/security/OTP_LOGIN_THREAT_MODEL.md O3).
						.requestMatchers(HttpMethod.POST, "/api/v1/auth/otp/challenges").permitAll()
						// Keycloak checks a code here. It has no user token; the handler requires the shared internal key (O6).
						.requestMatchers(HttpMethod.POST, "/api/v1/internal/auth/otp/verify").permitAll()
						// Platform staff routes: refused before the request body or path is read, so a person without a
						// platform role learns nothing about what the route accepts. Each endpoint still checks its own
						// permission (defence in depth).
						.requestMatchers("/api/v1/admin/**", "/api/v1/audit/**")
						.hasAnyRole(java.util.Arrays.stream(Role.values()).map(Enum::name).toArray(String[]::new))
						.anyRequest().authenticated())
				.oauth2ResourceServer(oauth2 -> oauth2.bearerTokenResolver(publicRoutesIgnoreCredentials())
						.jwt(jwt -> jwt.jwtAuthenticationConverter(new ActorJwtConverter(actors, properties.mfa().requiredLevel()))))
				.exceptionHandling(e -> e.accessDeniedHandler(new AuditingAccessDeniedHandler(audit, request -> {
					// Matching a request to its handler records the route pattern on the request, which is all the
					// audit entry uses; the handler itself is never run.
					try {
						var mapping = mappings.getIfAvailable();
						if (mapping != null) {
							org.springframework.web.util.ServletRequestPathUtils.parseAndCache(request);
							mapping.getHandler(request);
						}
					}
					catch (Exception ignored) {
						// no route recorded; the denial itself is still audited
					}
				})))
				.addFilterAfter(new RateLimitFilter(limiter, limits), BearerTokenAuthenticationFilter.class)
				.headers(headers -> headers
						.contentSecurityPolicy(csp -> csp.policyDirectives("default-src 'none'; frame-ancestors 'none'"))
						.frameOptions(HeadersConfigurer.FrameOptionsConfig::deny)
						.referrerPolicy(ref -> ref.policy(ReferrerPolicy.NO_REFERRER))
						.permissionsPolicyHeader(pp -> pp.policy("camera=(), microphone=(), geolocation=(), payment=(), usb=()"))
						.httpStrictTransportSecurity(hsts -> hsts.includeSubDomains(true).maxAgeInSeconds(31_536_000)));
		return http.build();
	}

	/**
	 * Public routes never look at credentials. Otherwise a phone holding an expired token, or a suspended account,
	 * would be answered with 401 on the emergency page, which must stay reachable for everyone.
	 */
	private static BearerTokenResolver publicRoutesIgnoreCredentials() {
		DefaultBearerTokenResolver standard = new DefaultBearerTokenResolver();
		return request -> {
			String path = request.getRequestURI();
			boolean isPublic = path.startsWith("/api/v1/public/") || path.startsWith("/actuator/health")
					|| path.startsWith("/api/v1/webhooks/payments/") || path.startsWith("/api/v1/auth/otp/")
					|| path.startsWith("/api/v1/internal/auth/otp/");
			return isPublic ? null : standard.resolve(request);
		};
	}

	/**
	 * Picked up by the resource server and added to its signature, issuer, audience and timestamp checks.
	 */
	@Bean
	OAuth2TokenValidator<Jwt> requiredClaimsValidator(SecurityProperties properties) {
		return new RequiredClaimsValidator(properties.jwt().maxLifetime());
	}

	@Bean
	CorsConfigurationSource corsConfigurationSource(SecurityProperties properties) {
		CorsConfiguration config = new CorsConfiguration();
		config.setAllowedOrigins(properties.cors().allowedOrigins());
		config.setAllowedMethods(List.of(HttpMethod.GET.name(), HttpMethod.POST.name(), HttpMethod.PUT.name(),
				HttpMethod.PATCH.name(), HttpMethod.DELETE.name(), HttpMethod.OPTIONS.name()));
		config.setAllowedHeaders(List.of(HttpHeaders.AUTHORIZATION, HttpHeaders.CONTENT_TYPE, HttpHeaders.ACCEPT,
				HttpHeaders.ACCEPT_LANGUAGE, "Idempotency-Key", "X-Correlation-Id"));
		config.setExposedHeaders(List.of("X-Correlation-Id"));
		config.setAllowCredentials(false);
		config.setMaxAge(1_800L);
		UrlBasedCorsConfigurationSource source = new UrlBasedCorsConfigurationSource();
		source.registerCorsConfiguration("/api/**", config);
		return source;
	}
}
