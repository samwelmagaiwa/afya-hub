package tz.healthcare.modules.telehealth.infrastructure.integration;

import java.io.IOException;
import java.net.URI;
import java.net.http.HttpClient;
import java.net.http.HttpRequest;
import java.net.http.HttpResponse;
import java.nio.charset.StandardCharsets;
import java.time.Duration;
import java.util.Base64;
import java.util.LinkedHashMap;
import java.util.List;
import java.util.Map;

import tools.jackson.core.JacksonException;
import tools.jackson.databind.json.JsonMapper;

import tz.healthcare.modules.telehealth.application.port.VideoProvider.VideoProviderException;

/**
 * Agora's channel management rule that removes people and keeps them out (ADR-007,
 * {@code POST /dev/v1/kicking-rule}). Nothing about the request or the answer is logged: the header is a credential.
 */
class AgoraChannelControl {

	/** The range Agora accepts for {@code time_in_seconds}; 0 would mean "remove but let back in at once". */
	static final long SHORTEST_BAN_SECONDS = 10;
	static final long LONGEST_BAN_SECONDS = 86_430;

	private static final JsonMapper JSON = JsonMapper.builder().build();

	private final HttpClient http = HttpClient.newBuilder().connectTimeout(Duration.ofSeconds(5))
			.followRedirects(HttpClient.Redirect.NEVER).build();
	private final URI endpoint;
	private final String appId;
	private final String authorization;

	AgoraChannelControl(URI apiBaseUrl, String appId, String customerId, String customerSecret) {
		AgoraProperties.requireSafe(apiBaseUrl);
		this.endpoint = apiBaseUrl.resolve("/dev/v1/kicking-rule");
		this.appId = appId;
		this.authorization = "Basic "
				+ Base64.getEncoder().encodeToString((customerId + ":" + customerSecret).getBytes(StandardCharsets.UTF_8));
	}

	void ban(String channel, Long uid, Duration duration) {
		Map<String, Object> body = new LinkedHashMap<>();
		body.put("appid", appId);
		body.put("cname", channel);
		if (uid != null) {
			body.put("uid", uid);
		}
		body.put("time_in_seconds", Math.clamp(duration.toSeconds(), SHORTEST_BAN_SECONDS, LONGEST_BAN_SECONDS));
		body.put("privileges", List.of("join_channel"));
		// Agora's guidance: allow the rule call at least 5 seconds, preferably 20.
		HttpRequest request = HttpRequest.newBuilder(endpoint).timeout(Duration.ofSeconds(20))
				.header("Authorization", authorization).header("Content-Type", "application/json")
				.header("Accept", "application/json")
				.POST(HttpRequest.BodyPublishers.ofString(JSON.writeValueAsString(body))).build();
		try {
			HttpResponse<String> response = http.send(request, HttpResponse.BodyHandlers.ofString());
			if (response.statusCode() != 200
					|| !"success".equals(JSON.readTree(response.body()).path("status").asString(""))) {
				throw new VideoProviderException("The provider refused the rule with status " + response.statusCode());
			}
		}
		catch (JacksonException ex) {
			throw new VideoProviderException("The provider sent an unreadable answer");
		}
		catch (IOException ex) {
			throw new VideoProviderException("The provider could not be reached", ex);
		}
		catch (InterruptedException ex) {
			Thread.currentThread().interrupt();
			throw new VideoProviderException("Interrupted while calling the provider", ex);
		}
	}
}
