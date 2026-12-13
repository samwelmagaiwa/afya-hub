package tz.healthcare.modules.identity.presentation.rest;

import java.util.UUID;

import org.springframework.security.access.prepost.PreAuthorize;
import org.springframework.web.bind.annotation.DeleteMapping;
import org.springframework.web.bind.annotation.GetMapping;
import org.springframework.web.bind.annotation.PathVariable;
import org.springframework.web.bind.annotation.PostMapping;
import org.springframework.web.bind.annotation.PutMapping;
import org.springframework.web.bind.annotation.RequestMapping;
import org.springframework.web.bind.annotation.RestController;

import jakarta.validation.constraints.Pattern;
import tz.healthcare.modules.identity.application.dto.UserView;
import tz.healthcare.modules.identity.application.service.IdentityService;
import tz.healthcare.shared.security.Role;

/**
 * Privilege administration. Platform administrators only; the service additionally refuses self-changes,
 * suspended targets and removal of the last administrator, and audits every change. Request bodies are not used:
 * everything is in the path, so there is nothing to mass-assign.
 */
@RestController
@RequestMapping("/api/v1/admin/users")
@PreAuthorize("hasAuthority('USER_ACCOUNT_MANAGE')")
class UserAdministrationController {

	private final IdentityService identity;

	UserAdministrationController(IdentityService identity) {
		this.identity = identity;
	}

	@GetMapping("/by-subject/{subject}")
	UserView bySubject(@PathVariable @Pattern(regexp = "^[A-Za-z0-9._:@-]{1,64}$") String subject) {
		return identity.findBySubject(subject);
	}

	@PutMapping("/{userId}/roles/{role}")
	UserView grant(@PathVariable UUID userId, @PathVariable Role role) {
		return identity.grantRole(userId, role);
	}

	@DeleteMapping("/{userId}/roles/{role}")
	UserView revoke(@PathVariable UUID userId, @PathVariable Role role) {
		return identity.revokeRole(userId, role);
	}

	@PostMapping("/{userId}/suspension")
	UserView suspend(@PathVariable UUID userId) {
		return identity.suspend(userId);
	}

	@DeleteMapping("/{userId}/suspension")
	UserView reactivate(@PathVariable UUID userId) {
		return identity.reactivate(userId);
	}
}
