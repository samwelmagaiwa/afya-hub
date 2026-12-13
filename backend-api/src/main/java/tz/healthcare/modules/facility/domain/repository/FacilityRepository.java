package tz.healthcare.modules.facility.domain.repository;

import java.time.Instant;
import java.util.List;
import java.util.Optional;
import java.util.UUID;

import tz.healthcare.modules.facility.domain.enums.AffiliationStatus;
import tz.healthcare.modules.facility.domain.enums.FacilityStatus;
import tz.healthcare.modules.facility.domain.enums.MemberRole;
import tz.healthcare.modules.facility.domain.model.Affiliation;
import tz.healthcare.modules.facility.domain.model.Facility;
import tz.healthcare.modules.facility.domain.model.FacilityLicence;

/** Outbound port for the facility registry. */
public interface FacilityRepository {

	/** Throws a conflict if another facility already has this HFR identifier in the jurisdiction. */
	void insertFacility(Facility facility);

	void insertLicence(UUID facilityId, FacilityLicence licence);

	void insertMember(UUID facilityId, UUID userId, MemberRole role);

	Optional<Facility> findFacility(UUID id);

	List<FacilityLicence> findLicences(UUID facilityId);

	/** The caller's active role at the facility, if any. This is the only source of facility context. */
	Optional<MemberRole> findActiveMemberRole(UUID facilityId, UUID userId);

	List<Facility> findByMember(UUID userId);

	long countSubmittedBy(UUID userId);

	List<Facility> findByStatus(FacilityStatus status, int limit, int offset);

	/** Compare-and-set on status. */
	boolean transition(UUID id, FacilityStatus from, FacilityStatus to, UUID decidedBy, Instant at, String reason,
			String sourceReference);

	/** Throws a conflict if the professional already has an open request or approved affiliation here. */
	void insertAffiliation(Affiliation affiliation);

	/** Only finds the affiliation if it belongs to the given facility. */
	Optional<Affiliation> findAffiliation(UUID facilityId, UUID affiliationId);

	List<Affiliation> findAffiliations(UUID facilityId, AffiliationStatus status);

	boolean decideAffiliation(UUID id, AffiliationStatus from, AffiliationStatus to, UUID decidedBy, Instant at);
}
