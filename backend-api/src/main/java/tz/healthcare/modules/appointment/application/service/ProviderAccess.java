package tz.healthcare.modules.appointment.application.service;

import java.util.List;
import java.util.Optional;
import java.util.UUID;

import org.springframework.stereotype.Component;

import tz.healthcare.shared.error.DomainExceptions.Forbidden;
import tz.healthcare.shared.ports.ProfessionalCatalogue;
import tz.healthcare.shared.ports.ProfessionalDirectory;
import tz.healthcare.shared.security.AccessMatrix;
import tz.healthcare.shared.security.Actor;
import tz.healthcare.shared.security.Permission;

/**
 * Decides whether the signed-in user acts as a professional, and may do what is being asked. The rights table is the
 * only source of what a profession may do; the registry says whether the professional is verified and current now.
 */
@Component
class ProviderAccess {

	record Provider(UUID professionalId, String displayName, String profession) {
	}

	private final ProfessionalDirectory directory;
	private final ProfessionalCatalogue catalogue;

	ProviderAccess(ProfessionalDirectory directory, ProfessionalCatalogue catalogue) {
		this.directory = directory;
		this.catalogue = catalogue;
	}

	/**
	 * @param mustBeCurrent true to require a verified, current professional (publishing, accepting); false for
	 *        actions that must stay possible after a suspension, such as declining or cancelling to release a patient
	 * @throws Forbidden for anyone who is not such a professional; the answer never says which test failed
	 */
	Provider require(Actor actor, Permission permission, boolean mustBeCurrent) {
		var ref = directory.findByUser(actor.userId()).orElseThrow(ProviderAccess::denied);
		Optional<ProfessionalCatalogue.Discoverable> current = catalogue.findDiscoverable(List.of(ref.professionalId()), null)
				.stream().findFirst();
		if (current.isEmpty()) {
			if (mustBeCurrent) {
				throw denied();
			}
			// Not current: only the identity matters (for declining or cancelling). The profession is unknown here, so
			// the rights table cannot be consulted and the caller gets no new rights from this path.
			return new Provider(ref.professionalId(), null, null);
		}
		var d = current.get();
		if (!AccessMatrix.of("PROFESSION:" + d.professionCode()).contains(permission)) {
			throw denied();
		}
		return new Provider(d.professionalId(), d.displayName(), d.professionCode());
	}

	private static Forbidden denied() {
		return new Forbidden("Access is denied.");
	}
}
