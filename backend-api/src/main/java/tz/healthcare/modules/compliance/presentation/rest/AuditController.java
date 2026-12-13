package tz.healthcare.modules.compliance.presentation.rest;

import java.util.List;
import java.util.UUID;

import org.springframework.security.access.prepost.PreAuthorize;
import org.springframework.web.bind.annotation.GetMapping;
import org.springframework.web.bind.annotation.RequestMapping;
import org.springframework.web.bind.annotation.RequestParam;
import org.springframework.web.bind.annotation.RestController;

import jakarta.validation.constraints.Max;
import jakarta.validation.constraints.Min;
import jakarta.validation.constraints.Pattern;
import tz.healthcare.modules.compliance.application.dto.AuditEventView;
import tz.healthcare.modules.compliance.application.dto.ChainVerification;
import tz.healthcare.modules.compliance.application.service.AuditQueryService;

/**
 * Read access to the audit trail for compliance and the data-protection officer only. Platform administrators
 * are deliberately excluded: the people who can change privileges must not be the only ones who can inspect the
 * record of those changes.
 */
@RestController
@RequestMapping("/api/v1/audit")
@PreAuthorize("hasAnyRole('COMPLIANCE_OFFICER','DPO_SECURITY_OFFICER')")
class AuditController {

	private final AuditQueryService queries;

	AuditController(AuditQueryService queries) {
		this.queries = queries;
	}

	@GetMapping("/events")
	List<AuditEventView> events(
			@RequestParam(required = false) @Pattern(regexp = "^[A-Z][A-Z0-9_]{2,63}$") String action,
			@RequestParam(required = false) UUID actor,
			@RequestParam(required = false) @Min(1) Long before,
			@RequestParam(defaultValue = "50") @Min(1) @Max(100) int size) {
		return queries.events(action, actor, before, size);
	}

	@GetMapping("/chain-verification")
	ChainVerification verify() {
		return queries.verifyChain();
	}
}
