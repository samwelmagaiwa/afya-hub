package tz.healthcare.modules.facility.domain.model;

import java.util.UUID;

public record Branch(UUID id, UUID facilityId, String name, String addressText, GeoPoint location, String status) {
}
