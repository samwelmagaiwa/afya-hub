package archfixtures.violating.modules.alpha.application.service;

import archfixtures.violating.modules.beta.application.service.BetaInternal;

/** Violation: module alpha uses an internal class of module beta. */
public class ReachesIntoBeta {

	BetaInternal other = new BetaInternal();
}
