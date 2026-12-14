package tz.healthcare.shared.ports;

import java.util.Collection;
import java.util.List;
import java.util.Map;
import java.util.Set;
import java.util.UUID;

import tz.healthcare.shared.model.ServiceFamily;
import tz.healthcare.shared.model.ServiceMode;

/**
 * Outbound port implemented by the facility registry. Discovery uses it to find verified facilities near a point and
 * the professionals approved to work at them, without reading another module's tables. It returns public facts only:
 * nothing about who administers a facility or about its licences.
 */
public interface FacilityDirectory {

	/**
	 * Verified facilities within {@code radiusMeters} of the point, best first: open ones before the rest, then nearest.
	 * The point is used for this one query and is not kept.
	 */
	List<FacilityHit> findVerifiedNear(double latitude, double longitude, int radiusMeters, Filter filter, int limit);

	/** Approved, current affiliations at the given facilities. */
	List<Affiliate> approvedAffiliates(Collection<UUID> facilityIds);

	/**
	 * @param service    only facilities that say they offer this family, or null
	 * @param mode       only with this delivery mode (needs a service), or null
	 * @param type       a facility type name, or null
	 * @param likeText   text already escaped for LIKE, matched against the names, or null
	 * @param openNowOnly only facilities known to be open now
	 */
	record Filter(ServiceFamily service, ServiceMode mode, String type, String likeText, boolean openNowOnly) {
	}

	/** {@code openNow} is null when the facility has published no opening hours. */
	record FacilityHit(UUID id, String name, String type, String jurisdiction, String addressText, double latitude,
			double longitude, double distanceMeters, Boolean openNow, Map<ServiceFamily, Set<ServiceMode>> services) {
	}

	record Affiliate(UUID facilityId, UUID professionalId, String roleAtFacility) {
	}
}
