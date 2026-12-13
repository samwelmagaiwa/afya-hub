package archfixtures.violating.modules.alpha.presentation.rest;

import org.springframework.web.bind.annotation.GetMapping;
import org.springframework.web.bind.annotation.RestController;

import archfixtures.violating.modules.alpha.application.dto.MisplacedEntity;

/** Violations: no authorization policy, an entity is exposed, and the path has no version. */
@RestController
public class OpenController {

	@GetMapping("/open")
	public MisplacedEntity open() {
		return new MisplacedEntity();
	}
}
