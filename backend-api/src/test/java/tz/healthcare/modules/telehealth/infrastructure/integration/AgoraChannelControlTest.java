package tz.healthcare.modules.telehealth.infrastructure.integration;

import static org.assertj.core.api.Assertions.assertThat;
import static org.assertj.core.api.Assertions.assertThatThrownBy;

import java.io.IOException;
import java.net.InetAddress;
import java.net.InetSocketAddress;
import java.net.URI;
import java.nio.charset.StandardCharsets;
import java.time.Duration;
import java.util.Base64;

import org.junit.jupiter.api.AfterEach;
import org.junit.jupiter.api.BeforeEach;
import org.junit.jupiter.api.Test;

import com.sun.net.httpserver.HttpServer;

import tz.healthcare.modules.telehealth.application.port.VideoProvider.VideoProviderException;

/** The request sent to Agora, against a local stand-in. Credentials here protect nothing. */
class AgoraChannelControlTest {

	private HttpServer server;
	private URI base;
	private String method;
	private String path;
	private String authorization;
	private String body;
	private int answerStatus = 200;
	private String answer = "{\"status\":\"success\",\"id\":1953}";

	@BeforeEach
	void start() throws IOException {
		server = HttpServer.create(new InetSocketAddress(InetAddress.getLoopbackAddress(), 0), 0);
		server.createContext("/", exchange -> {
			method = exchange.getRequestMethod();
			path = exchange.getRequestURI().getPath();
			authorization = exchange.getRequestHeaders().getFirst("Authorization");
			body = new String(exchange.getRequestBody().readAllBytes(), StandardCharsets.UTF_8);
			byte[] out = answer.getBytes(StandardCharsets.UTF_8);
			exchange.sendResponseHeaders(answerStatus, out.length);
			exchange.getResponseBody().write(out);
			exchange.close();
		});
		server.start();
		base = URI.create("http://127.0.0.1:" + server.getAddress().getPort());
	}

	@AfterEach
	void stop() {
		server.stop(0);
	}

	private AgoraChannelControl control() {
		return new AgoraChannelControl(base, "app-id", "customer", "secret");
	}

	@Test
	void removingOneParticipant_bansTheirNumberInThatChannel() {
		control().ban("chan", 4_294_967_295L, Duration.ofSeconds(660));

		assertThat(method).isEqualTo("POST");
		assertThat(path).isEqualTo("/dev/v1/kicking-rule");
		assertThat(authorization)
				.isEqualTo("Basic " + Base64.getEncoder().encodeToString("customer:secret".getBytes(StandardCharsets.UTF_8)));
		assertThat(body).isEqualTo(
				"{\"appid\":\"app-id\",\"cname\":\"chan\",\"uid\":4294967295,\"time_in_seconds\":660,\"privileges\":[\"join_channel\"]}");
	}

	@Test
	void closingAChannel_namesNoParticipant_andTheTimeStaysInAgorasRange() {
		control().ban("chan", null, Duration.ofSeconds(1));
		assertThat(body).doesNotContain("uid").contains("\"time_in_seconds\":10");
		control().ban("chan", null, Duration.ofDays(3));
		assertThat(body).contains("\"time_in_seconds\":86430");
	}

	@Test
	void anythingButSuccess_isAFailure_withoutLeakingTheCredential() {
		answerStatus = 401;
		assertThatThrownBy(() -> control().ban("chan", null, Duration.ofSeconds(60))).isInstanceOf(VideoProviderException.class)
				.hasMessageContaining("401").hasMessageNotContaining("secret").hasMessageNotContaining("chan");
		answerStatus = 200;
		answer = "{\"message\":\"no\"}";
		assertThatThrownBy(() -> control().ban("chan", null, Duration.ofSeconds(60))).isInstanceOf(VideoProviderException.class);
		answer = "<html>";
		assertThatThrownBy(() -> control().ban("chan", null, Duration.ofSeconds(60))).isInstanceOf(VideoProviderException.class);
		server.stop(0);
		assertThatThrownBy(() -> control().ban("chan", null, Duration.ofSeconds(60))).isInstanceOf(VideoProviderException.class);
	}
}
