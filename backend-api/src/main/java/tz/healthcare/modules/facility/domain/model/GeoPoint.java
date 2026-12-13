package tz.healthcare.modules.facility.domain.model;

import tz.healthcare.shared.error.DomainExceptions.RuleViolation;

/**
 * A WGS 84 position inside Tanzania's bounding box (HCP-ARCH-003 section 9: validate latitude and longitude).
 * Rejects coordinates that are obviously wrong, such as swapped latitude and longitude or 0,0.
 */
public record GeoPoint(double latitude, double longitude) {

	private static final double MIN_LAT = -11.8;
	private static final double MAX_LAT = -0.9;
	private static final double MIN_LON = 29.3;
	private static final double MAX_LON = 40.5;

	public GeoPoint {
		if (!Double.isFinite(latitude) || !Double.isFinite(longitude) || latitude < MIN_LAT || latitude > MAX_LAT
				|| longitude < MIN_LON || longitude > MAX_LON) {
			throw new RuleViolation("The location is outside Tanzania.");
		}
	}
}
