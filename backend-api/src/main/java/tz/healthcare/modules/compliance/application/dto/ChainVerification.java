package tz.healthcare.modules.compliance.application.dto;

/** Result of walking the whole audit chain. {@code firstBrokenSeq} is null when the chain is intact. */
public record ChainVerification(boolean intact, long eventsChecked, Long firstBrokenSeq) {
}
