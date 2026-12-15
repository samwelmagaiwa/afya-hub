package tz.healthcare.modules.payment.domain.repository;

import java.time.Instant;
import java.time.LocalDate;
import java.util.List;
import java.util.Optional;
import java.util.UUID;

import tz.healthcare.modules.payment.domain.model.PaymentIntent;
import tz.healthcare.modules.payment.domain.model.ReconciliationException;
import tz.healthcare.modules.payment.domain.model.Refund;
import tz.healthcare.modules.payment.domain.model.Dispute;
import tz.healthcare.modules.payment.domain.model.StatementLine;

/** Outbound port for provider statements and the exceptions found when they are matched. */
public interface StatementRepository {

	record StatementSummary(LocalDate statementDate, String provider, int lineCount, Instant fetchedAt, long openExceptions) {
	}

	boolean exists(String provider, LocalDate day);

	Optional<LocalDate> lastDay(String provider);

	/** Keeps the statement as it arrived. False if one for that day was stored meanwhile. */
	boolean store(UUID id, String provider, LocalDate day, List<StatementLine> lines, Instant at);

	void markIntentMatched(UUID id, Instant at);

	void markRefundMatched(UUID id, Instant at);

	void markDisputeMatched(UUID id, Instant at);

	/** Raises an exception once per problem: true if it is new. */
	boolean raise(ReconciliationException exception);

	/** Successful payments of the provider that settled before {@code before} and match no statement line yet. */
	List<PaymentIntent> unmatchedIntents(String provider, Instant before, int limit);

	List<Refund> unmatchedRefunds(String provider, Instant before, int limit);

	List<Dispute> unmatchedDisputes(String provider, Instant before, int limit);

	List<ReconciliationException> listExceptions(String status, int limit, int offset);

	Optional<ReconciliationException> findException(UUID id);

	/** False if it was already resolved. */
	boolean resolve(UUID id, UUID by, String note, Instant at);

	List<StatementSummary> recentStatements(int limit);
}
