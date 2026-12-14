package tz.healthcare.modules.encounter.application.service;

import java.util.Optional;
import java.util.UUID;

import org.springframework.stereotype.Service;
import org.springframework.transaction.annotation.Transactional;

import tz.healthcare.modules.encounter.application.service.EncounterAccessPolicy.Reader;
import tz.healthcare.modules.encounter.domain.repository.EncounterRepository;
import tz.healthcare.shared.ports.EncounterDirectory;
import tz.healthcare.shared.security.Actor;

/** Answers other clinical modules: may this caller see this encounter, and as whom. It writes nothing and audits nothing. */
@Service
public class EncounterDirectoryService implements EncounterDirectory {

	private final EncounterRepository repository;
	private final EncounterAccessPolicy policy;

	EncounterDirectoryService(EncounterRepository repository, EncounterAccessPolicy policy) {
		this.repository = repository;
		this.policy = policy;
	}

	@Override
	@Transactional(value = "encountersTx", readOnly = true)
	public Optional<EncounterAccess> find(Actor actor, UUID encounterId) {
		return repository.find(encounterId).flatMap(e -> {
			Reader reader = policy.readerOf(actor, e);
			if (reader == null) {
				return Optional.empty();
			}
			return Optional.of(new EncounterAccess(new EncounterRef(e.id(), e.appointmentId(), e.status().name(),
					e.family(), e.mode(), e.professionalId(), e.patientId(), e.subjectId(),
					e.subjectPublicId(), e.facilityId()), reader == Reader.PROVIDER, reader == Reader.PATIENT));
		});
	}
}
