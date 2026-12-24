package tz.healthcare.modules.identity.domain.repository;

import java.time.Instant;
import java.util.Optional;
import java.util.UUID;

/** Outbound port for sign-in code challenges. Every lookup key is a keyed hash; the code itself is never stored. */
public interface OtpChallengeRepository {

	/** What verification needs about one challenge. */
	record Challenge(UUID id, String phoneIndex, String phoneEncrypted, String codeHash, String state, int wrongAttempts,
			Instant expiresAt) {
	}

	/** Serialises requests for one number for the rest of the transaction, so two parallel requests cannot both pass a limit. */
	void lockNumber(String phoneIndex);

	long countForNumberSince(String phoneIndex, Instant since);

	long countForDeviceSince(String deviceIndex, Instant since);

	long countForSourceSince(String sourceIndex, Instant since);

	long countAllSince(Instant since);

	Optional<Instant> latestCreatedForNumber(String phoneIndex);

	long wrongAttemptsForNumberSince(String phoneIndex, Instant since);

	/** Marks every still-active challenge of the number as replaced. */
	void replaceActive(String phoneIndex);

	void insert(UUID id, String phoneIndex, String phoneEncrypted, String deviceIndex, String sourceIndex, String codeHash,
			Instant createdAt, Instant expiresAt);

	/** Reads a challenge and holds its row until the transaction ends, so parallel guesses take turns. */
	Optional<Challenge> findForUpdate(UUID id);

	void markUsed(UUID id, Instant at);

	/** Adds one wrong attempt and locks the challenge when it reaches the limit. Returns true if it is now locked. */
	boolean recordWrongAttempt(UUID id, int limit);

	void markLocked(UUID id);

	/** Removes challenges (and sandbox messages) created before the cut-off. Returns the number of challenges removed. */
	int deleteCreatedBefore(Instant cutoff);
}
