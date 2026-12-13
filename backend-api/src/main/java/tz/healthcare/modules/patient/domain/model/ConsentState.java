package tz.healthcare.modules.patient.domain.model;

import java.time.Instant;

import tz.healthcare.modules.patient.domain.enums.ConsentPurpose;

/** The latest event for one purpose. {@code granted} is false for a withdrawal. */
public record ConsentState(ConsentPurpose purpose, boolean granted, String noticeVersion, Instant capturedAt) {
}
