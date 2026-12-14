package tz.healthcare.modules.appointment.domain.model;

import java.time.Instant;
import java.util.UUID;

import tz.healthcare.shared.model.ServiceFamily;
import tz.healthcare.shared.model.ServiceMode;

/** A bookable period a professional offers at a facility. {@code status} is OPEN or WITHDRAWN. {@code equipmentModel} is
 * set for a home visit only (who supplies what) and {@code professionalUserId} is who to notify; neither is a person's data. */
public record Slot(UUID id, UUID professionalId, UUID professionalUserId, UUID facilityId, ServiceFamily family,
		ServiceMode mode, String equipmentModel, Instant startsAt, Instant endsAt, String status, Instant createdAt, Price price) {
}
