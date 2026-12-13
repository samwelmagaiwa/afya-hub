package archfixtures.clean.modules.alpha.presentation.rest;

import org.springframework.security.access.prepost.PreAuthorize;
import org.springframework.web.bind.annotation.GetMapping;
import org.springframework.web.bind.annotation.RequestMapping;
import org.springframework.web.bind.annotation.RestController;

import archfixtures.clean.modules.alpha.application.service.ThingService;

/** Sample: a controller with an authorization policy that only uses the application layer. */
@RestController
@RequestMapping("/api/v1/things")
public class ThingController {

	ThingService service = new ThingService();

	@GetMapping
	@PreAuthorize("hasAuthority('thing:read')")
	public String list() {
		return "ok";
	}
}
