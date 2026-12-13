package tz.healthcare.modules.professional.domain.enums;

import tz.healthcare.shared.model.Jurisdiction;

/**
 * Professions the registry accepts and the regulator that owns each register (HCP-CLIN-002 section 4). Zanzibar has
 * no confirmed mapping yet, so its authority is explicitly unmapped and every Zanzibar application is a manual review.
 * Physiotherapy and radiology regulators must be confirmed before launch (HCP-CLIN-002 section 4).
 */
public enum Profession {
	MEDICAL_PRACTITIONER("MCT"),
	DENTIST("MCT"),
	NURSE("TNMC"),
	MIDWIFE("TNMC"),
	PHARMACIST("PHARMACY_COUNCIL"),
	LABORATORY_PRACTITIONER("HEALTH_LABORATORY_COUNCIL"),
	/** Performs tests and handles specimens but cannot authorise a result (HCP-CLIN-002). */
	LABORATORY_TECHNICIAN("HEALTH_LABORATORY_COUNCIL"),
	RADIOGRAPHER("RADIOLOGY_COUNCIL"),
	PHYSIOTHERAPIST("HPRS");

	private final String mainlandAuthority;

	Profession(String mainlandAuthority) {
		this.mainlandAuthority = mainlandAuthority;
	}

	public String authorityFor(Jurisdiction jurisdiction) {
		return jurisdiction == Jurisdiction.TZ_MAINLAND ? mainlandAuthority : "ZANZIBAR_UNMAPPED";
	}
}
