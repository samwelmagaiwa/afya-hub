package tz.healthcare.modules.facility.domain.model;

import java.time.LocalDate;

/** A licence as claimed by the facility. It counts only after an officer verifies the facility against the source. */
public record FacilityLicence(String authority, String licenceType, String licenceNumber, LocalDate validTo) {
}
