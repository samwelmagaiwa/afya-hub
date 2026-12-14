package tz.healthcare.modules.clinical.domain.model;

import java.time.Instant;
import java.util.UUID;

import tz.healthcare.modules.clinical.domain.enums.CancelReason;

public record Cancellation(UUID prescriptionId, UUID professionalId, CancelReason reason, Instant cancelledAt) {
}
