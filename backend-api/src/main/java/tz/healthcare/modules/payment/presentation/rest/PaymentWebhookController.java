package tz.healthcare.modules.payment.presentation.rest;

import java.io.IOException;

import org.springframework.http.ResponseEntity;
import org.springframework.security.access.prepost.PreAuthorize;
import org.springframework.web.bind.annotation.PathVariable;
import org.springframework.web.bind.annotation.PostMapping;
import org.springframework.web.bind.annotation.RequestHeader;
import org.springframework.web.bind.annotation.RequestMapping;
import org.springframework.web.bind.annotation.RestController;

import jakarta.servlet.http.HttpServletRequest;
import tz.healthcare.modules.payment.application.service.PaymentWebhookService;

/**
 * The provider's callbacks. Public because the provider has no account: it is authenticated by its signature, checked
 * before anything in the body is read (docs/security/PHASE5A_THREAT_MODEL.md D6). Answers carry no body, so a caller
 * learns only what it needs to stop or to retry.
 */
@RestController
@RequestMapping("/api/v1/webhooks/payments")
@PreAuthorize("permitAll()")
class PaymentWebhookController {

	static final int MAX_BODY_BYTES = 16 * 1024;

	private final PaymentWebhookService webhooks;

	PaymentWebhookController(PaymentWebhookService webhooks) {
		this.webhooks = webhooks;
	}

	@PostMapping("/{provider}")
	ResponseEntity<Void> receive(@PathVariable String provider,
			@RequestHeader(name = "X-Afya-Signature", required = false) String signature, HttpServletRequest request)
			throws IOException {
		if (request.getContentLengthLong() > MAX_BODY_BYTES) {
			return ResponseEntity.status(413).build();
		}
		// At most one byte more than allowed is read, so a body with no length cannot fill the memory either.
		byte[] body = request.getInputStream().readNBytes(MAX_BODY_BYTES + 1);
		if (body.length > MAX_BODY_BYTES) {
			return ResponseEntity.status(413).build();
		}
		return switch (webhooks.receive(provider, signature, body)) {
			case PROCESSED, DUPLICATE, IGNORED -> ResponseEntity.ok().build();
			case BAD_SIGNATURE -> ResponseEntity.status(401).build();
			case UNKNOWN_PROVIDER -> ResponseEntity.notFound().build();
			case MALFORMED -> ResponseEntity.badRequest().build();
		};
	}
}
