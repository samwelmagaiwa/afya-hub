package tz.healthcare.modules.payment.infrastructure.provider;

import java.nio.charset.StandardCharsets;
import java.security.MessageDigest;
import java.sql.Timestamp;
import java.time.Instant;
import java.util.HexFormat;
import java.util.Optional;
import java.util.UUID;
import java.util.regex.Pattern;

import javax.crypto.Mac;
import javax.crypto.spec.SecretKeySpec;

import org.springframework.beans.factory.annotation.Qualifier;
import org.springframework.boot.autoconfigure.condition.ConditionalOnProperty;
import org.springframework.jdbc.core.simple.JdbcClient;
import org.springframework.stereotype.Component;

import tools.jackson.databind.json.JsonMapper;
import tz.healthcare.modules.payment.application.port.PaymentProvider;
import tz.healthcare.modules.payment.application.service.PaymentProperties;

/**
 * A stand-in provider for development and tests, with its own books in {@code payments.sandbox_charges}. It exists only
 * when {@code afya.payments.sandbox.enabled=true}, and then only with a webhook secret of at least 32 characters.
 * Callbacks are signed {@code t=<seconds>,v1=<hex HMAC-SHA256 of "t.body">} and valid for five minutes either way.
 * A real provider replaces it with its own adapter (docs/security/PHASE5A_THREAT_MODEL.md D5, D6).
 */
@Component
@ConditionalOnProperty(prefix = "afya.payments.sandbox", name = "enabled", havingValue = "true")
public class SandboxPaymentProvider implements PaymentProvider {

	public static final String CODE = "SANDBOX";
	static final long TOLERANCE_SECONDS = 300;
	private static final Pattern HEADER = Pattern.compile("^t=(\\d{1,12}),v1=([0-9a-f]{64})$");
	private static final Pattern EVENT_ID = Pattern.compile("^[A-Za-z0-9_-]{8,64}$");
	private static final Pattern REFERENCE = Pattern.compile("^[A-Za-z0-9_-]{8,40}$");

	private final byte[] secret;
	private final JdbcClient jdbc;
	private final JsonMapper mapper;

	SandboxPaymentProvider(PaymentProperties properties, @Qualifier("paymentsJdbc") JdbcClient jdbc, JsonMapper mapper) {
		String configured = properties.sandbox().webhookSecret();
		if (configured == null || configured.length() < 32) {
			throw new IllegalStateException(
					"The sandbox payment provider is enabled but afya.payments.sandbox.webhook-secret is missing or shorter than 32 characters.");
		}
		this.secret = configured.getBytes(StandardCharsets.UTF_8);
		this.jdbc = jdbc;
		this.mapper = mapper;
	}

	@Override
	public String code() {
		return CODE;
	}

	@Override
	public String createCharge(String merchantReference, long amount, String currency) {
		String reference = "sbx_" + UUID.randomUUID().toString().replace("-", "");
		jdbc.sql("INSERT INTO payments.sandbox_charges (provider_reference, merchant_reference, amount, currency, created_at) "
				+ "VALUES (:r, :m, :a, :c, :at)").param("r", reference).param("m", merchantReference).param("a", amount)
				.param("c", currency).param("at", Timestamp.from(Instant.now())).update();
		return reference;
	}

	@Override
	public ProviderStatus queryStatus(String providerReference) {
		return jdbc.sql("SELECT state FROM payments.sandbox_charges WHERE provider_reference = :r")
				.param("r", providerReference).query(String.class).optional().map(state -> switch (state) {
					case "SUCCEEDED" -> ProviderStatus.SUCCEEDED;
					case "FAILED" -> ProviderStatus.FAILED;
					case "PENDING" -> ProviderStatus.PENDING;
					default -> ProviderStatus.UNKNOWN;
				}).orElse(ProviderStatus.UNKNOWN);
	}

	@Override
	public boolean verifySignature(String signatureHeader, byte[] body, Instant now) {
		if (signatureHeader == null || signatureHeader.length() > 100 || body == null) {
			return false;
		}
		var m = HEADER.matcher(signatureHeader);
		if (!m.matches()) {
			return false;
		}
		long timestamp = Long.parseLong(m.group(1));
		if (Math.abs(now.getEpochSecond() - timestamp) > TOLERANCE_SECONDS) {
			return false;
		}
		byte[] expected = hmac(timestamp, body);
		byte[] given = HexFormat.of().parseHex(m.group(2));
		return MessageDigest.isEqual(expected, given);
	}

	@Override
	public Optional<CallbackEvent> parse(byte[] body) {
		try {
			Wire w = mapper.readValue(body, Wire.class);
			if (w.eventId() == null || !EVENT_ID.matcher(w.eventId()).matches() || w.merchantReference() == null
					|| !REFERENCE.matcher(w.merchantReference()).matches() || w.amount() == null || w.amount() < 0
					|| w.currency() == null || w.currency().length() != 3) {
				return Optional.empty();
			}
			String claimed = "SUCCEEDED".equals(w.status()) || "FAILED".equals(w.status()) ? w.status() : "OTHER";
			return Optional.of(new CallbackEvent(w.eventId(), w.merchantReference(), claimed, w.amount(), w.currency()));
		}
		catch (RuntimeException notInOurFormat) {
			return Optional.empty();
		}
	}

	private byte[] hmac(long timestamp, byte[] body) {
		try {
			Mac mac = Mac.getInstance("HmacSHA256");
			mac.init(new SecretKeySpec(secret, "HmacSHA256"));
			mac.update((timestamp + ".").getBytes(StandardCharsets.UTF_8));
			return mac.doFinal(body);
		}
		catch (java.security.GeneralSecurityException ex) {
			throw new IllegalStateException("HMAC-SHA256 is not available", ex);
		}
	}

	/** The sandbox's callback format. Unknown fields make the callback malformed. */
	record Wire(String eventId, String merchantReference, String status, Long amount, String currency) {
	}
}
