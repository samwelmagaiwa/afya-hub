package tz.healthcare.modules.discovery.application.dto;

import java.util.List;
import java.util.UUID;

/**
 * What discovery returns. Every field is public information about a verified facility or professional. The searcher's
 * own location is never in a response. Distances are rounded to 0.1 km.
 */
public final class DiscoveryDtos {

	private DiscoveryDtos() {
	}

	/** One service family a facility says it offers: a claim by the facility, not a verified fact. */
	public record ClaimedService(String family, List<String> modes) {
	}

	public record FacilityResult(UUID id, String name, String type, String jurisdiction, String addressText,
			double latitude, double longitude, double distanceKm, Boolean openNow, boolean verified,
			List<ClaimedService> services) {
	}

	public record ProviderResult(UUID providerId, String displayName, String profession, String jurisdiction,
			String roleAtFacility, boolean verified, FacilityRef facility) {
	}

	public record FacilityRef(UUID id, String name, String type, String addressText, double distanceKm,
			Boolean openNow) {
	}

	/**
	 * @param searchedRadiusKm the ring that produced these results
	 * @param expanded         true if nothing was found in the first ring asked for and the search went wider
	 */
	public record SearchResult<T>(List<T> items, int searchedRadiusKm, boolean expanded) {
	}

	public record SearchQuery(double latitude, double longitude, Integer radiusKm, String service, String mode,
			String type, String text, Boolean openNow, String profession, int size) {
	}
}
