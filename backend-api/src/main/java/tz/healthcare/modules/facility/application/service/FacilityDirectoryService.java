package tz.healthcare.modules.facility.application.service;

import java.time.Clock;
import java.time.ZoneId;
import java.time.ZonedDateTime;
import java.util.Collection;
import java.util.List;
import java.util.Map;
import java.util.Optional;
import java.util.Set;
import java.util.UUID;

import org.springframework.stereotype.Service;
import org.springframework.transaction.annotation.Transactional;

import tz.healthcare.modules.facility.domain.enums.FacilityStatus;
import tz.healthcare.modules.facility.domain.repository.FacilityRepository;
import tz.healthcare.shared.model.ServiceFamily;
import tz.healthcare.shared.model.ServiceMode;
import tz.healthcare.shared.ports.FacilityDirectory;

/**
 * Answers discovery's questions with public facts only. It does not know who is asking and keeps nothing about the
 * question: the point and the filter exist for the length of one call.
 */
@Service
class FacilityDirectoryService implements FacilityDirectory {

	/** Opening hours are published in local time. */
	private static final ZoneId LOCAL = ZoneId.of("Africa/Dar_es_Salaam");

	private final FacilityRepository repository;
	private final Clock clock;

	FacilityDirectoryService(FacilityRepository repository) {
		this.repository = repository;
		this.clock = Clock.system(LOCAL);
	}

	@Override
	@Transactional(value = "facilitiesTx", readOnly = true)
	public List<FacilityHit> findVerifiedNear(double latitude, double longitude, int radiusMeters, Filter filter,
			int limit) {
		ZonedDateTime now = ZonedDateTime.now(clock);
		List<FacilityHit> hits = repository.findVerifiedNear(latitude, longitude, radiusMeters, filter,
				now.getDayOfWeek().getValue(), now.toLocalTime(), limit);
		Map<UUID, Map<ServiceFamily, Set<ServiceMode>>> services = repository
				.findServicesOf(hits.stream().map(FacilityHit::id).toList());
		return hits.stream().map(h -> new FacilityHit(h.id(), h.name(), h.type(), h.jurisdiction(), h.addressText(),
				h.latitude(), h.longitude(), h.distanceMeters(), h.openNow(), services.getOrDefault(h.id(), Map.of())))
				.toList();
	}

	@Override
	@Transactional(value = "facilitiesTx", readOnly = true)
	public Optional<VerifiedFacility> verifiedFacility(UUID facilityId) {
		return repository.findFacility(facilityId).filter(f -> f.status() == FacilityStatus.VERIFIED)
				.map(f -> new VerifiedFacility(f.id(), f.legalName(), f.type().name(), f.addressText(),
						repository.findServicesOf(List.of(f.id())).getOrDefault(f.id(), Map.of())));
	}

	@Override
	@Transactional(value = "facilitiesTx", readOnly = true)
	public List<VerifiedFacility> approvedFacilitiesOf(UUID professionalId) {
		return repository.findApprovedFacilityIds(professionalId).stream().map(this::verifiedFacility)
				.flatMap(Optional::stream).toList();
	}

	@Override
	@Transactional(value = "facilitiesTx", readOnly = true)
	public boolean isApprovedAffiliate(UUID facilityId, UUID professionalId) {
		return repository.isApprovedAffiliate(facilityId, professionalId);
	}

	@Override
	@Transactional(value = "facilitiesTx", readOnly = true)
	public Optional<String> activeMemberRole(UUID facilityId, UUID userId) {
		return repository.findActiveMemberRole(facilityId, userId).map(Enum::name);
	}

	@Override
	@Transactional(value = "facilitiesTx", readOnly = true)
	public List<Affiliate> approvedAffiliates(Collection<UUID> facilityIds) {
		return repository.findApprovedAffiliates(facilityIds);
	}
}
