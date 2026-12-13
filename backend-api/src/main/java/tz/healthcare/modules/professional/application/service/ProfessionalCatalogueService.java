package tz.healthcare.modules.professional.application.service;

import java.util.Collection;
import java.util.List;
import java.util.UUID;

import org.springframework.stereotype.Service;
import org.springframework.transaction.annotation.Transactional;

import tz.healthcare.modules.professional.domain.repository.ProfessionalRepository;
import tz.healthcare.shared.ports.ProfessionalCatalogue;

/** The public view of verified professionals for discovery. It adds nothing to what the repository returns. */
@Service
class ProfessionalCatalogueService implements ProfessionalCatalogue {

	private final ProfessionalRepository repository;

	ProfessionalCatalogueService(ProfessionalRepository repository) {
		this.repository = repository;
	}

	@Override
	@Transactional(value = "professionalsTx", readOnly = true)
	public List<Discoverable> findDiscoverable(Collection<UUID> professionalIds, String professionCode) {
		return repository.findDiscoverable(professionalIds, professionCode);
	}
}
