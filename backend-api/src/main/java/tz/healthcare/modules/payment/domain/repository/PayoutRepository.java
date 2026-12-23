package tz.healthcare.modules.payment.domain.repository;

import java.time.Instant;
import java.util.List;
import java.util.Optional;
import java.util.UUID;

import tz.healthcare.modules.payment.domain.enums.PayoutStatus;
import tz.healthcare.modules.payment.domain.model.Payout;
import tz.healthcare.modules.payment.domain.model.PayoutAccount;
import tz.healthcare.modules.payment.domain.model.PayoutBalance;

/** Payout destinations, payouts, what is owed, and the notification outbox, in the {@code payments} schema. */
public interface PayoutRepository {

	// ---- destinations ----

	Optional<PayoutAccount> findAccount(UUID professionalId);

	/** Locks the destination row: the lock that serialises requests, approvals and changes for one professional. */
	Optional<PayoutAccount> lockAccount(UUID professionalId);

	void createAccountIfAbsent(UUID professionalId, UUID userId, Instant at);

	/** True if this blind index is the active or pending number of any professional other than the one given. */
	boolean numberTaken(String blind, UUID exceptProfessionalId);

	void setPending(UUID professionalId, String cipher, String mask, String blind, Instant effectiveAt, Instant at);

	boolean clearPending(UUID professionalId, Instant at);

	/** Makes the pending number active (version + 1) if its delay has passed. */
	boolean promotePending(UUID professionalId, Instant at);

	List<PayoutAccount> findDuePending(Instant now, int limit);

	// ---- payouts ----

	void insert(Payout payout);

	Optional<Payout> find(UUID id);

	Optional<Payout> lock(UUID id);

	Optional<Payout> findByMerchantReference(String merchantPayoutReference);

	Optional<Payout> findByProviderReference(String provider, String providerPayoutReference);

	boolean hasOpenPayout(UUID professionalId);

	List<Payout> listForProfessional(UUID professionalId, int limit, int offset);

	List<Payout> list(PayoutStatus status, int limit, int offset);

	boolean review(UUID id, UUID reviewer, String note, Instant at);

	boolean approve(UUID id, UUID decider, String note, Instant at);

	/** Rejects from REQUESTED or REVIEWED; {@code stage} is "REVIEW" or "DECISION" and says whose note and name it is. */
	boolean reject(UUID id, String stage, UUID by, String note, Instant at);

	boolean cancel(UUID id, Instant at);

	boolean markSubmitted(UUID id, String provider, String providerPayoutReference, Instant at);

	boolean finish(UUID id, PayoutStatus to, Instant at);

	void appendHistory(UUID payoutId, PayoutStatus from, PayoutStatus to, String actorKind, String reason, Instant at);

	// ---- what is owed ----

	/** The balance of one professional as of {@code now}, with visits completed on or before {@code cutoff} counted as seasoned. */
	PayoutBalance balance(UUID professionalId, Instant cutoff);

	/** Records when the visit was completed, once. */
	boolean setServiceCompleted(UUID intentId, Instant completedAt);

	// ---- statements ----

	List<Payout> unmatchedPayouts(String provider, Instant settledBefore, int limit);

	void markPayoutMatched(UUID id, Instant at);

	// ---- notification outbox ----

	void enqueueNotification(String kind, UUID recipientUserId, UUID subjectId, Instant at);

	List<OutboxRow> claimNotifications(int limit);

	void markNotificationSent(long id, Instant at);

	void markNotificationFailed(long id);

	record OutboxRow(long id, String kind, UUID recipientUserId, UUID subjectId) {
	}
}
