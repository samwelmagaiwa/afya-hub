package tz.healthcare.modules.followup.domain.model;

import java.time.Instant;
import java.util.UUID;

import tz.healthcare.modules.followup.domain.enums.ReviewAction;

public record FollowUpReview(UUID followUpId, UUID professionalId, ReviewAction action, String noteEnc, Instant reviewedAt) {
}
