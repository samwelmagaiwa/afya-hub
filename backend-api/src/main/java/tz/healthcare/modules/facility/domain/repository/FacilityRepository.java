package tz.healthcare.modules.facility.domain.repository;

import java.time.Instant;
import java.time.LocalDate;
import java.util.List;
import java.util.Optional;
import java.util.UUID;

import tz.healthcare.modules.facility.domain.enums.AffiliationStatus;
import tz.healthcare.modules.facility.domain.enums.FacilityStatus;
import tz.healthcare.modules.facility.domain.enums.MemberRole;
import tz.healthcare.modules.facility.domain.enums.LicenceStatus;
import tz.healthcare.modules.facility.domain.model.Affiliation;
import tz.healthcare.modules.facility.domain.model.Branch;
import tz.healthcare.modules.facility.domain.model.ChangeEvent;
import tz.healthcare.modules.facility.domain.model.Facility;
import tz.healthcare.modules.facility.domain.model.FacilityLicence;
import tz.healthcare.modules.facility.domain.model.GeoPoint;
import tz.healthcare.modules.facility.domain.model.OperatingHours;
import tz.healthcare.shared.model.Jurisdiction;

/** Outbound port for the facility registry. */
public interface FacilityRepository {

	/** What this caller's key created, if it is still remembered. */
	Optional<tz.healthcare.shared.idempotency.IdempotencyKey.Stored> findIdempotent(UUID userId, String key);

	/** Throws a conflict if a concurrent request stored the same key first. */
	void storeIdempotent(UUID userId, String key, String requestHash, UUID resourceId, Instant at);

	/** Throws a conflict if another facility already has this HFR identifier in the jurisdiction. */
	void insertFacility(Facility facility);

	/** Throws a conflict if the facility already has this authority and licence number. */
	void insertLicence(UUID facilityId, FacilityLicence licence);

	Optional<FacilityLicence> findLicence(UUID facilityId, UUID licenceId);

	long countLicences(UUID facilityId);

	/** Compare-and-set on the licence status. */
	boolean decideLicence(UUID facilityId, UUID licenceId, LicenceStatus from, LicenceStatus to, UUID decidedBy,
			Instant at, String reason, String sourceReference);

	/** Moves every licence of the facility that is in {@code from} to {@code to}; used when the facility is decided. */
	void decideLicencesOf(UUID facilityId, LicenceStatus from, LicenceStatus to, UUID decidedBy, Instant at,
			String sourceReference);

	/** Verified facilities whose name contains the text, optionally of one type and jurisdiction. */
	List<Facility> searchVerified(String escapedText, String type, Jurisdiction jurisdiction, int limit);

	void updateProfile(UUID facilityId, String tradingName, String addressText, GeoPoint location);

	List<OperatingHours> findHours(UUID facilityId);

	void replaceHours(UUID facilityId, List<OperatingHours> hours);

	void insertChange(UUID facilityId, ChangeEvent event);

	// ---- services a facility says it offers, and discovery ----

	java.util.Map<tz.healthcare.shared.model.ServiceFamily, java.util.Set<tz.healthcare.shared.model.ServiceMode>> findServices(
			UUID facilityId);

	void replaceServices(UUID facilityId,
			java.util.Map<tz.healthcare.shared.model.ServiceFamily, java.util.Set<tz.healthcare.shared.model.ServiceMode>> services);

	java.util.Map<UUID, java.util.Map<tz.healthcare.shared.model.ServiceFamily, java.util.Set<tz.healthcare.shared.model.ServiceMode>>> findServicesOf(
			java.util.Collection<UUID> facilityIds);

	/** Verified facilities near a point, with {@code open now} worked out for the given weekday (1 to 7) and time. */
	List<tz.healthcare.shared.ports.FacilityDirectory.FacilityHit> findVerifiedNear(double latitude, double longitude,
			int radiusMeters, tz.healthcare.shared.ports.FacilityDirectory.Filter filter, int weekday,
			java.time.LocalTime now, int limit);

	boolean isApprovedAffiliate(UUID facilityId, UUID professionalId);

	/** Facilities where the professional's affiliation is approved, current and started (at most 50). */
	List<UUID> findApprovedFacilityIds(UUID professionalId);

	List<tz.healthcare.shared.ports.FacilityDirectory.Affiliate> findApprovedAffiliates(
			java.util.Collection<UUID> facilityIds);

	List<ChangeEvent> findChanges(UUID facilityId, int limit);

	/** Throws a conflict if the facility already has a branch with this name. */
	void insertBranch(Branch branch);

	long countBranches(UUID facilityId);

	List<Branch> findBranches(UUID facilityId);

	Optional<Branch> findBranch(UUID facilityId, UUID branchId);

	boolean closeBranch(UUID facilityId, UUID branchId, Instant at);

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
