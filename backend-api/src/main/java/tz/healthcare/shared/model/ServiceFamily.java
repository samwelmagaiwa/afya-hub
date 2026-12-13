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
	PHARMACY(Set.of("HOSPITAL", "DISPENSARY", "PHARMACY"), EnumSet.of(ServiceMode.FACILITY)),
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
}
