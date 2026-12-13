package tz.healthcare.modules.facility.domain.model;

import java.time.LocalTime;

/** Opening hours for one weekday (1 = Monday to 7 = Sunday), within a single day. */
public record OperatingHours(int weekday, LocalTime opens, LocalTime closes) {

	public OperatingHours {
		if (weekday < 1 || weekday > 7 || opens == null || closes == null || !opens.isBefore(closes)) {
			throw new IllegalArgumentException("invalid operating hours");
		}
	}
}
