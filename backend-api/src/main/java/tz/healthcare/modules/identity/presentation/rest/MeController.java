package tz.healthcare.modules.identity.presentation.rest;

import org.springframework.security.access.prepost.PreAuthorize;
import org.springframework.web.bind.annotation.GetMapping;
import org.springframework.web.bind.annotation.RequestMapping;
import org.springframework.web.bind.annotation.RestController;

import tz.healthcare.modules.identity.application.dto.UserView;
import tz.healthcare.modules.identity.application.service.IdentityService;

/** The caller's own account. There is no way to ask for anyone else's through this endpoint. */
@RestController
@RequestMapping("/api/v1/users")
@PreAuthorize("isAuthenticated()")
class MeController {

	private final IdentityService identity;

	MeController(IdentityService identity) {
		this.identity = identity;
	}

	@GetMapping("/me")
	UserView me() {
		return identity.me();
	}
}
