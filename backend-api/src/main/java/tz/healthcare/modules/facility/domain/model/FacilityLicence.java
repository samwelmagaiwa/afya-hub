package tz.healthcare.modules.facility.domain.model;

import java.time.LocalDate;
import java.util.UUID;

import tz.healthcare.modules.facility.domain.enums.LicenceStatus;

/**
 * A licence as claimed by the facility. It counts only once a verification officer has checked it against its
 * source and it has not passed its end date.
 */
public record FacilityLicence(UUID id, String authority, String licenceType, String licenceNumber, LocalDate validTo,
		LicenceStatus status) {

	public boolean isValidOn(LocalDate day) {
		return status == LicenceStatus.VERIFIED && !validTo.isBefore(day);
	}
}
