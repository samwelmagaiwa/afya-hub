package tz.healthcare.modules.professional.domain.repository;

import java.time.Instant;
import java.time.LocalDate;
import java.util.List;
import java.util.Optional;
import java.util.UUID;

import tz.healthcare.modules.professional.domain.enums.ProfessionalStatus;
import tz.healthcare.modules.professional.domain.model.ProfessionalProfile;
import tz.healthcare.modules.professional.domain.model.ProfessionalRegistration;
import tz.healthcare.modules.professional.domain.model.RegistryLookup;

/** Outbound port for the professional registry. */
public interface ProfessionalRepository {

	void insertLookup(RegistryLookup lookup);

	Optional<RegistryLookup> findLookup(UUID id);

	/** Marks the lookup used. Returns false if it was already used (concurrent submission). */
	boolean markLookupUsed(UUID id, Instant at);

	/** True if another application with the same registration number is still open or verified. */
	boolean existsOtherClaim(String authorityCode, String numberBlindIndex);

	void insertProfile(ProfessionalProfile profile);

	void insertRegistration(ProfessionalRegistration registration);

	Optional<ProfessionalProfile> findProfileByUser(UUID userId);

	Optional<ProfessionalProfile> findProfile(UUID id);

	/**
	 * Professionals who may be shown to the public: profile verified, registration verified and active and not past
	 * its end date. Only the fields that may be shown.
	 */
	List<tz.healthcare.shared.ports.ProfessionalCatalogue.Discoverable> findDiscoverable(
			java.util.Collection<UUID> ids, String professionCode);

	Optional<ProfessionalRegistration> findRegistration(UUID professionalId);

	List<ProfessionalProfile> findByStatus(ProfessionalStatus status, int limit, int offset);

	/** Compare-and-set on status: returns false if the profile was not in {@code from}. */
	boolean transition(UUID id, ProfessionalStatus from, ProfessionalStatus to, Instant decidedAt);

	/** Returns false if the profile was not awaiting the applicant's answer. */
	boolean resubmit(UUID id, String qualificationSummary, Instant at);

	/** Fills in the source facts on approval. Throws if another professional already holds this number verified. */
	void markVerified(UUID professionalId, LocalDate validTo, String sourceReference, String restrictions, Instant checkedAt);

	void markNotVerified(UUID professionalId, String normalizedStatus);

	void insertEvent(UUID professionalId, String eventType, UUID actorUserId, String sourceReference, String reason,
			ProfessionalStatus outcomeStatus);
}
