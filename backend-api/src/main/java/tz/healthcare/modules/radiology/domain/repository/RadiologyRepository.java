package tz.healthcare.modules.radiology.domain.repository;

import java.time.Instant;
import java.util.List;
import java.util.Optional;
import java.util.UUID;

import tz.healthcare.modules.radiology.domain.model.Examination;
import tz.healthcare.modules.radiology.domain.model.ImagingOrder;

public interface RadiologyRepository {

	/** Serialises work on one order or consultation until the transaction ends. */
	void lock(UUID id);

	/** False if the code is already used. */
	boolean insertExamination(Examination examination);

	Optional<Examination> findExamination(UUID id);

	/** Every status when {@code status} is null. */
	List<Examination> examinations(String status, int limit);

	boolean recordExaminationEvent(UUID examinationId, String event, UUID by, Instant at);

	record Offering(Examination examination, int priceTzs, boolean offered) {
	}

	void saveOffering(UUID facilityId, UUID examinationId, int priceTzs, boolean offered, UUID by, Instant at);

	List<Offering> offerings(UUID facilityId);

	void insertOrder(ImagingOrder order);

	Optional<ImagingOrder> findOrder(UUID id);

	List<ImagingOrder> ofEncounter(UUID encounterId);

	List<ImagingOrder> ofPatient(UUID patientId, int limit);

	/**
	 * A centre's referrals that are not cancelled: work still to do first (no report yet, or a critical report nobody has
	 * acknowledged), then finished ones; newest first in each. The two are limited separately, so that finished referrals
	 * never push waiting work out.
	 */
	List<ImagingOrder> workQueue(UUID facilityId, int openLimit, int finishedLimit);

	void cancel(UUID orderId, UUID by, Instant at);

	void schedule(UUID orderId, Instant when, UUID by, Instant at);

	boolean perform(UUID orderId, UUID by, Instant at);

	void insertReport(UUID orderId, int version, String contentEnc, boolean critical, String correctionReason, UUID by,
			String reporterName, Instant at);

	boolean acknowledge(UUID orderId, int version, UUID by, Instant at);

	// ---- result notifications (docs/security/PHASE7D_THREAT_MODEL.md) ----

	record OutboxRow(long id, String kind, UUID recipientUserId, UUID subjectId) {
	}

	/** A released critical result nobody has acknowledged, whose next escalation is due. */
	record Overdue(UUID orderId, int version, int level, UUID orderedBy, UUID releasedBy) {
	}

	void enqueueNotification(String kind, UUID recipientUserId, UUID subjectId, Instant at);

	List<OutboxRow> claimNotifications(int limit);

	void markNotificationSent(long id, Instant at);

	void markNotificationFailed(long id);

	int deleteNotificationsSentBefore(Instant before);

	/** Only the latest released version of a result, not acknowledged, last raised before {@code before}. */
	List<Overdue> overdueCriticals(Instant before, int maxLevel, int limit);

	/** False if this level was already recorded. */
	boolean recordEscalation(UUID orderId, int version, int level, Instant at);

	/**
	 * Referrals this user asked for that have a released, unacknowledged critical result, longest waiting first: if the
	 * list is cut short it is never the most overdue that is left out.
	 */
	List<ImagingOrder> awaitingAcknowledgement(UUID orderedBy, int limit);
}
