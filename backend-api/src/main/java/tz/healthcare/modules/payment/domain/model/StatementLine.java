package tz.healthcare.modules.payment.domain.model;

import java.time.Instant;

/** One line of a provider's daily statement: a charge, a refund or a chargeback, by the provider's own reference. */
public record StatementLine(String kind, String providerReference, long amount, String currency, Instant occurredAt) {
}
