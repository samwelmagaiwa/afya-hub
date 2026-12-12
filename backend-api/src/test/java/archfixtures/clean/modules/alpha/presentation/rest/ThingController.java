package archfixtures.clean.modules.alpha.presentation.rest;

import org.springframework.security.access.prepost.PreAuthorize;
import org.springframework.web.bind.annotation.GetMapping;
import org.springframework.web.bind.annotation.RestController;

import archfixtures.clean.modules.alpha.application.service.ThingService;

/** Sample: a controller with an authorization policy that only uses the application layer. */
@RestController
public class ThingController {

	ThingService service = new ThingService();

	@GetMapping("/things")
	@PreAuthorize("hasAuthority('thing:read')")
	public String list() {
		return "ok";
	}
}
