package tz.healthcare.modules.telehealth.application.service;

import java.time.Duration;
import java.time.Instant;
import java.util.List;
import java.util.Set;
import java.util.UUID;

import org.springframework.stereotype.Component;

import tz.healthcare.shared.ports.AppointmentDirectory.AppointmentRef;
import tz.healthcare.shared.ports.ProfessionalCatalogue;
import tz.healthcare.shared.security.AccessMatrix;
import tz.healthcare.shared.security.Permission;

/** Which appointments may have a video visit, and when (threat model T2, T3). One place, so calls and the job agree. */
@Component
class SessionRules {

	/** CONFIRMED, and the two states that only follow from it. */
	private static final Set<String> LIVE_CONFIRMED = Set.of("CONFIRMED", "CHECKED_IN", "IN_PROGRESS");

	private final ProfessionalCatalogue catalogue;
	private final TelehealthProperties properties;

	SessionRules(ProfessionalCatalogue catalogue, TelehealthProperties properties) {
		this.catalogue = catalogue;
		this.properties = properties;
	}

	/** Whether a new visit may be opened for this appointment. */
	boolean remoteAndConfirmed(AppointmentRef a) {
		return remote(a) && LIVE_CONFIRMED.contains(a.status());
	}

	/**
	 * Whether a visit that is already open goes on. The clinician may complete the consultation record while the call is
	 * still running, which marks the appointment completed: that must not cut the call or lose the visit's outcome.
	 */
	boolean openVisitMayContinue(AppointmentRef a) {
		return remoteAndConfirmed(a) || remote(a) && "COMPLETED".equals(a.status());
	}

	private static boolean remote(AppointmentRef a) {
		return "TELE_CONSULT".equals(a.mode());
	}

	Instant opensAt(Instant startsAt) {
		return startsAt.minus(Duration.ofMinutes(properties.earlyJoinMinutes()));
	}

	Instant closesAt(Instant endsAt) {
		return endsAt.plus(Duration.ofMinutes(properties.lateJoinMinutes()));
	}

	/** Verified and current now, in a profession that may hold remote consultations. */
	boolean professionalMayConduct(UUID professionalId) {
		return catalogue.findDiscoverable(List.of(professionalId), null).stream().anyMatch(
				d -> AccessMatrix.of("PROFESSION:" + d.professionCode()).contains(Permission.TELECONSULT_CONDUCT));
	}
}
