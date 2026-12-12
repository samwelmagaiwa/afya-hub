package archfixtures.violating.modules.alpha.presentation.rest;

import org.springframework.web.bind.annotation.GetMapping;
import org.springframework.web.bind.annotation.RestController;

import archfixtures.violating.modules.alpha.application.dto.MisplacedEntity;

/** Violations: no authorization policy on the endpoint, and an entity is exposed. */
@RestController
public class OpenController {

	@GetMapping("/open")
	public MisplacedEntity open() {
		return new MisplacedEntity();
	}
}
