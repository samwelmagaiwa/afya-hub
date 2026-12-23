package tz.healthcare.modules.payment.infrastructure.provider;

import java.nio.charset.StandardCharsets;
import java.security.MessageDigest;
import java.sql.Timestamp;
import java.time.Instant;
import java.time.LocalDate;
import java.time.ZoneOffset;
import java.util.ArrayList;
import java.util.HexFormat;
import java.util.List;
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
import tz.healthcare.modules.payment.domain.model.StatementLine;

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
	private static final Pattern DISPUTE_ID = Pattern.compile("^[A-Za-z0-9_-]{8,64}$");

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
	public String createRefund(String merchantRefundReference, String providerReference, long amount, String currency) {
		// The merchant reference is the idempotency key: a repeat returns the refund already made.
		var existing = jdbc.sql("SELECT provider_refund_reference FROM payments.sandbox_refunds WHERE merchant_refund_reference = :m")
				.param("m", merchantRefundReference).query(String.class).optional();
		if (existing.isPresent()) {
			return existing.get();
		}
		String reference = "sbr_" + UUID.randomUUID().toString().replace("-", "");
		jdbc.sql("INSERT INTO payments.sandbox_refunds (provider_refund_reference, merchant_refund_reference, provider_reference, "
				+ "amount, currency, created_at) VALUES (:r, :m, :p, :a, :c, :at)").param("r", reference)
				.param("m", merchantRefundReference).param("p", providerReference).param("a", amount).param("c", currency)
				.param("at", Timestamp.from(Instant.now())).update();
		return reference;
	}

	@Override
	public String createPayout(String merchantPayoutReference, String destination, long amount, String currency) {
		// The merchant reference is the idempotency key: a repeat returns the payout already made. Only a masked form of the
		// number is kept, even here.
		var existing = jdbc.sql("SELECT provider_payout_reference FROM payments.sandbox_payouts WHERE merchant_payout_reference = :m")
				.param("m", merchantPayoutReference).query(String.class).optional();
		if (existing.isPresent()) {
			return existing.get();
		}
		String mask = destination.length() > 6 ? destination.substring(0, 3) + "*****" + destination.substring(destination.length() - 3)
				: "***";
		String reference = "sbp_" + UUID.randomUUID().toString().replace("-", "");
		jdbc.sql("INSERT INTO payments.sandbox_payouts (provider_payout_reference, merchant_payout_reference, destination_mask, "
				+ "amount, currency, created_at) VALUES (:r, :m, :d, :a, :c, :at)").param("r", reference)
				.param("m", merchantPayoutReference).param("d", mask).param("a", amount).param("c", currency)
				.param("at", Timestamp.from(Instant.now())).update();
		return reference;
	}

	@Override
	public ProviderStatus queryPayout(String providerPayoutReference) {
		return jdbc.sql("SELECT state FROM payments.sandbox_payouts WHERE provider_payout_reference = :r")
				.param("r", providerPayoutReference).query(String.class).optional().map(SandboxPaymentProvider::status)
				.orElse(ProviderStatus.UNKNOWN);
	}

	@Override
	public ProviderStatus queryRefund(String providerRefundReference) {
		return jdbc.sql("SELECT state FROM payments.sandbox_refunds WHERE provider_refund_reference = :r")
				.param("r", providerRefundReference).query(String.class).optional().map(SandboxPaymentProvider::status)
				.orElse(ProviderStatus.UNKNOWN);
	}

	@Override
	public DisputeState queryDispute(String providerDisputeId) {
		return jdbc.sql("SELECT state FROM payments.sandbox_disputes WHERE provider_dispute_id = :d")
				.param("d", providerDisputeId).query(String.class).optional().map(state -> switch (state) {
					case "OPEN" -> DisputeState.OPEN;
					case "WON" -> DisputeState.WON;
					case "LOST" -> DisputeState.LOST;
					default -> DisputeState.UNKNOWN;
				}).orElse(DisputeState.UNKNOWN);
	}

	@Override
	public List<StatementLine> fetchStatement(LocalDate day) {
		Timestamp from = Timestamp.from(day.atStartOfDay(ZoneOffset.UTC).toInstant());
		Timestamp to = Timestamp.from(day.plusDays(1).atStartOfDay(ZoneOffset.UTC).toInstant());
		List<StatementLine> lines = new ArrayList<>();
		lines.addAll(jdbc.sql("SELECT provider_reference, amount, currency, COALESCE(settled_at, created_at) AS at "
				+ "FROM payments.sandbox_charges WHERE state = 'SUCCEEDED' AND COALESCE(settled_at, created_at) >= :f "
				+ "AND COALESCE(settled_at, created_at) < :t ORDER BY 4, 1").param("f", from).param("t", to)
				.query((rs, n) -> new StatementLine("CHARGE", rs.getString(1), rs.getLong(2), rs.getString(3).strip(),
						rs.getTimestamp(4).toInstant()))
				.list());
		lines.addAll(jdbc.sql("SELECT provider_refund_reference, amount, currency, COALESCE(settled_at, created_at) AS at "
				+ "FROM payments.sandbox_refunds WHERE state = 'SUCCEEDED' AND COALESCE(settled_at, created_at) >= :f "
				+ "AND COALESCE(settled_at, created_at) < :t ORDER BY 4, 1").param("f", from).param("t", to)
				.query((rs, n) -> new StatementLine("REFUND", rs.getString(1), rs.getLong(2), rs.getString(3).strip(),
						rs.getTimestamp(4).toInstant()))
				.list());
		lines.addAll(jdbc.sql("SELECT provider_payout_reference, amount, currency, COALESCE(settled_at, created_at) AS at "
				+ "FROM payments.sandbox_payouts WHERE state = 'SUCCEEDED' AND COALESCE(settled_at, created_at) >= :f "
				+ "AND COALESCE(settled_at, created_at) < :t ORDER BY 4, 1").param("f", from).param("t", to)
				.query((rs, n) -> new StatementLine("PAYOUT", rs.getString(1), rs.getLong(2), rs.getString(3).strip(),
						rs.getTimestamp(4).toInstant()))
				.list());
		lines.addAll(jdbc.sql("SELECT provider_dispute_id, amount, currency, closed_at FROM payments.sandbox_disputes "
				+ "WHERE state = 'LOST' AND closed_at >= :f AND closed_at < :t ORDER BY 4, 1").param("f", from).param("t", to)
				.query((rs, n) -> new StatementLine("CHARGEBACK", rs.getString(1), rs.getLong(2), rs.getString(3).strip(),
						rs.getTimestamp(4).toInstant()))
				.list());
		return lines;
	}

	private static ProviderStatus status(String state) {
		return switch (state) {
			case "SUCCEEDED" -> ProviderStatus.SUCCEEDED;
			case "FAILED" -> ProviderStatus.FAILED;
			case "PENDING" -> ProviderStatus.PENDING;
			default -> ProviderStatus.UNKNOWN;
		};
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
			String type = w.type() == null ? "PAYMENT" : w.type();
			if (w.eventId() == null || !EVENT_ID.matcher(w.eventId()).matches() || w.merchantReference() == null
					|| !REFERENCE.matcher(w.merchantReference()).matches() || w.amount() == null || w.amount() < 0
					|| w.currency() == null || w.currency().length() != 3) {
				return Optional.empty();
			}
			boolean dispute = "DISPUTE".equals(type);
			if (!List.of("PAYMENT", "REFUND", "DISPUTE", "PAYOUT").contains(type)
					|| (dispute != (w.referenceId() != null))
					|| (dispute && !DISPUTE_ID.matcher(w.referenceId()).matches())) {
				return Optional.empty();
			}
			List<String> known = dispute ? List.of("OPENED", "WON", "LOST") : List.of("SUCCEEDED", "FAILED");
			String claimed = known.contains(w.status()) ? w.status() : "OTHER";
			return Optional.of(new CallbackEvent(w.eventId(), type, w.merchantReference(), w.referenceId(), claimed,
					w.amount(), w.currency()));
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
	record Wire(String eventId, String type, String merchantReference, String referenceId, String status, Long amount,
			String currency) {
	}
}
