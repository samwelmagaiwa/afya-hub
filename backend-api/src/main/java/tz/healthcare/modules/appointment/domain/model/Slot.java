package tz.healthcare.modules.appointment.domain.model;

import java.time.Instant;
import java.util.UUID;

import tz.healthcare.shared.model.ServiceFamily;
import tz.healthcare.shared.model.ServiceMode;

/** A bookable period a professional offers at a facility. {@code status} is OPEN or WITHDRAWN. */
public record Slot(UUID id, UUID professionalId, UUID facilityId, ServiceFamily family, ServiceMode mode,
		Instant startsAt, Instant endsAt, String status, Instant createdAt) {
}
