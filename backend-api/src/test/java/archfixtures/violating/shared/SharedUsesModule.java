package archfixtures.violating.shared;

import archfixtures.violating.modules.alpha.domain.model.SpringInDomain;

/** Violation: shared code depends on a module. */
public class SharedUsesModule {

	SpringInDomain module;
}
