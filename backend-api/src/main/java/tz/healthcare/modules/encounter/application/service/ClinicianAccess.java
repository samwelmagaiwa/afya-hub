package tz.healthcare.modules.encounter.application.service;

import java.util.List;

import org.springframework.stereotype.Component;

import tz.healthcare.shared.error.DomainExceptions.Forbidden;
import tz.healthcare.shared.ports.ProfessionalCatalogue;
import tz.healthcare.shared.ports.ProfessionalDirectory;
import tz.healthcare.shared.security.AccessMatrix;
import tz.healthcare.shared.security.Actor;
import tz.healthcare.shared.security.Permission;

/**
 * Decides whether the signed-in user acts as a verified, current professional whose profession holds a clinical right.
 * Unlike scheduling, there is no weaker path for a suspended professional: clinical content needs a current one.
 * The answer never says which test failed.
 */
@Component
class ClinicianAccess {

	record Clinician(java.util.UUID professionalId, String displayName) {
	}

	private final ProfessionalDirectory directory;
	private final ProfessionalCatalogue catalogue;

	ClinicianAccess(ProfessionalDirectory directory, ProfessionalCatalogue catalogue) {
		this.directory = directory;
		this.catalogue = catalogue;
	}

	Clinician require(Actor actor, Permission permission) {
		var ref = directory.findByUser(actor.userId()).orElseThrow(ClinicianAccess::denied);
		var current = catalogue.findDiscoverable(List.of(ref.professionalId()), null).stream().findFirst()
				.orElseThrow(ClinicianAccess::denied);
		if (!AccessMatrix.of("PROFESSION:" + current.professionCode()).contains(permission)) {
			throw denied();
		}
		return new Clinician(current.professionalId(), current.displayName());
	}

	private static Forbidden denied() {
		return new Forbidden("Access is denied.");
	}
}
