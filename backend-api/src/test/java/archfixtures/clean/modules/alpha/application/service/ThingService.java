package archfixtures.clean.modules.alpha.application.service;

import archfixtures.clean.modules.alpha.domain.model.Thing;
import archfixtures.clean.modules.beta.domain.events.BetaHappened;

/** Sample: uses its own domain and another module's published event, which is allowed. */
public class ThingService {

	Thing react(BetaHappened event) {
		return new Thing(event.id());
	}
}
