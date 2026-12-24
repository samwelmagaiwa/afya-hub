package tz.healthcare.modules.followup.domain.repository;

import java.time.Instant;
import java.util.List;
import java.util.Optional;
import java.util.UUID;

import tz.healthcare.modules.followup.domain.model.CareEpisode;
import tz.healthcare.modules.followup.domain.model.FollowUp;
import tz.healthcare.modules.followup.domain.model.FollowUpResponse;
import tz.healthcare.modules.followup.domain.model.FollowUpReview;
import tz.healthcare.modules.followup.domain.model.StoredFollowUp;
import tz.healthcare.shared.idempotency.IdempotencyKey;

/** Storage for care episodes and follow-ups. Every write is one fact; a second one for the same thing returns false. */
public interface FollowUpRepository {

	Optional<IdempotencyKey.Stored> findIdempotent(UUID userId, String key);

	void storeIdempotent(UUID userId, String key, String requestHash, UUID resourceId, Instant at);

	/** False if the encounter already has an episode. */
	boolean insertEpisode(CareEpisode episode);

	Optional<CareEpisode> findEpisode(UUID id);

	Optional<CareEpisode> findEpisodeByEncounter(UUID encounterId);

	/** False if the episode is already closed. */
	boolean insertClosure(UUID episodeId, UUID professionalId, Instant at);

	void insertFollowUp(FollowUp followUp);

	int countFollowUps(UUID episodeId);

	Optional<StoredFollowUp> findFollowUp(UUID id);

	List<StoredFollowUp> byEpisode(UUID episodeId);

	List<StoredFollowUp> byPatient(UUID patientId, int limit);

	List<StoredFollowUp> byProfessional(UUID professionalId, int limit);

	/** False if it was already cancelled. */
	boolean insertCancellation(UUID followUpId, UUID professionalId, Instant at);

	/** False if the follow-up was already answered. */
	boolean insertResponse(FollowUpResponse response);

	/** False if the response was already reviewed. */
	boolean insertReview(FollowUpReview review);
}
