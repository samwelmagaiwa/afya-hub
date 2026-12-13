package tz.healthcare.modules.facility.domain.model;

import java.time.Instant;
import java.util.UUID;

/** One change to a facility-owned field. Values are business data (names, addresses, hours), never personal data. */
public record ChangeEvent(UUID changedBy, Instant changedAt, String field, String oldValue, String newValue) {
}
