package tz.healthcare.modules.laboratory.domain.repository;

import java.time.Instant;
import java.util.List;
import java.util.Optional;
import java.util.UUID;

import tz.healthcare.modules.laboratory.domain.model.LabOrder;
import tz.healthcare.modules.laboratory.domain.model.LabTest;

public interface LaboratoryRepository {

	/** Serialises work on one order or consultation until the transaction ends. */
	void lock(UUID orderId);

	/** False if the code is already used. */
	boolean insertTest(LabTest test);

	Optional<LabTest> findTest(UUID id);

	/** Every status when {@code status} is null. */
	List<LabTest> tests(String status, int limit);

	boolean recordTestEvent(UUID testId, String event, UUID by, Instant at);

	record Offering(LabTest test, int priceTzs, boolean offered) {
	}

	void saveOffering(UUID facilityId, UUID testId, int priceTzs, boolean offered, UUID by, Instant at);

	List<Offering> offerings(UUID facilityId);

	void insertOrder(LabOrder order);

	Optional<LabOrder> findOrder(UUID id);

	List<LabOrder> ofEncounter(UUID encounterId);

	List<LabOrder> ofPatient(UUID patientId, int limit);

	/**
	 * A laboratory's referrals that are not cancelled: work still to do first (a test with no authorised result, a
	 * correction waiting, or a critical result nobody has acknowledged), then finished ones; newest first in each. The two
	 * are limited separately, so that finished referrals never push waiting work out.
	 */
	List<LabOrder> workQueue(UUID facilityId, int openLimit, int finishedLimit);

	void cancel(UUID orderId, UUID by, Instant at);

	/** False if the accession number is taken. */
	boolean insertSpecimen(UUID id, UUID orderId, String accession, UUID by, Instant at);

	/** The order a specimen belongs to. */
	Optional<UUID> orderOfSpecimen(UUID specimenId);

	boolean decideSpecimen(UUID specimenId, boolean received, String reason, UUID by, Instant at);

	void insertResult(UUID orderId, UUID testId, int version, String valuesEnc, String correctionReason, UUID by, Instant at);

	boolean authorise(UUID orderId, UUID testId, int version, boolean critical, UUID by, Instant at);

	boolean acknowledge(UUID orderId, UUID testId, int version, UUID by, Instant at);

	// ---- result notifications (docs/security/PHASE7D_THREAT_MODEL.md) ----

	record OutboxRow(long id, String kind, UUID recipientUserId, UUID subjectId) {
	}

	/** A released critical result nobody has acknowledged, whose next escalation is due. */
	record Overdue(UUID orderId, UUID testId, int version, int level, UUID orderedBy, UUID releasedBy) {
	}

	void enqueueNotification(String kind, UUID recipientUserId, UUID subjectId, Instant at);

	List<OutboxRow> claimNotifications(int limit);

	void markNotificationSent(long id, Instant at);

	void markNotificationFailed(long id);

	int deleteNotificationsSentBefore(Instant before);

	/** Only the latest released version of a result, not acknowledged, last raised before {@code before}. */
	List<Overdue> overdueCriticals(Instant before, int maxLevel, int limit);

	/** False if this level was already recorded. */
	boolean recordEscalation(UUID orderId, UUID testId, int version, int level, Instant at);

	/**
	 * Referrals this user asked for that have a released, unacknowledged critical result, longest waiting first: if the
	 * list is cut short it is never the most overdue that is left out.
	 */
	List<LabOrder> awaitingAcknowledgement(UUID orderedBy, int limit);
}
