package tz.healthcare.shared.model;

import java.util.EnumSet;
import java.util.Set;

/**
 * The service families a facility can say it offers (HCP-CLIN-002 section 6), and where each can be delivered. The
 * facility types that can offer a family, and the delivery modes it allows, are an assumption pending clinical and
 * regulatory sign-off (docs/security/PHASE2_DISCOVERY_THREAT_MODEL.md, D7): the point is that discovery never returns
 * a facility that could not offer what the caller asked for.
 *
 * <p>Facility types are given by name because this package must not depend on any module.
 */
public enum ServiceFamily {

	CONSULTATION(Set.of("HOSPITAL", "CLINIC", "DISPENSARY"),
			EnumSet.of(ServiceMode.FACILITY, ServiceMode.HOME_VISIT, ServiceMode.TELE_CONSULT)),
	NURSING(Set.of("HOSPITAL", "CLINIC", "DISPENSARY"), EnumSet.of(ServiceMode.FACILITY, ServiceMode.HOME_VISIT)),
	PHYSIOTHERAPY(Set.of("HOSPITAL", "CLINIC"),
			EnumSet.of(ServiceMode.FACILITY, ServiceMode.HOME_VISIT, ServiceMode.TELE_CONSULT)),
	/** {@code HOME_VISIT} means the pharmacy delivers (PHASE6C E9); it needs regulatory sign-off like the rest. */
	PHARMACY(Set.of("HOSPITAL", "DISPENSARY", "PHARMACY"), EnumSet.of(ServiceMode.FACILITY, ServiceMode.HOME_VISIT)),
	LABORATORY(Set.of("HOSPITAL", "CLINIC", "LABORATORY", "DIAGNOSTIC_CENTRE"),
			EnumSet.of(ServiceMode.FACILITY, ServiceMode.HOME_VISIT)),
	RADIOLOGY(Set.of("HOSPITAL", "DIAGNOSTIC_CENTRE"), EnumSet.of(ServiceMode.FACILITY));

	private final Set<String> facilityTypes;
	private final Set<ServiceMode> modes;

	ServiceFamily(Set<String> facilityTypes, Set<ServiceMode> modes) {
		this.facilityTypes = facilityTypes;
		this.modes = modes;
	}

	public boolean offeredBy(String facilityType) {
		return facilityTypes.contains(facilityType);
	}

	public boolean allows(ServiceMode mode) {
		return modes.contains(mode);
	}

	/**
	 * The service family a profession practises. An assumption pending clinical and regulatory sign-off
	 * (docs/security/PHASE3_APPOINTMENTS_THREAT_MODEL.md, D3): a physiotherapist does not publish consultation
	 * slots, a laboratory technician does not publish radiology slots. Unknown professions practise nothing.
	 */
	public boolean practisedBy(String professionCode) {
		return professionCode != null && switch (this) {
			case CONSULTATION -> Set.of("MEDICAL_PRACTITIONER", "DENTIST").contains(professionCode);
			case NURSING -> Set.of("NURSE", "MIDWIFE").contains(professionCode);
			case PHYSIOTHERAPY -> "PHYSIOTHERAPIST".equals(professionCode);
			case PHARMACY -> "PHARMACIST".equals(professionCode);
			case LABORATORY -> Set.of("LABORATORY_PRACTITIONER", "LABORATORY_TECHNICIAN").contains(professionCode);
			case RADIOLOGY -> "RADIOGRAPHER".equals(professionCode);
		};
	}
}
