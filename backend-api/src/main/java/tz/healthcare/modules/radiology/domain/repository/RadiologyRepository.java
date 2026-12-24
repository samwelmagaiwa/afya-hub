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

	List<ImagingOrder> ofFacility(UUID facilityId, int limit);

	void cancel(UUID orderId, UUID by, Instant at);

	void schedule(UUID orderId, Instant when, UUID by, Instant at);

	boolean perform(UUID orderId, UUID by, Instant at);

	void insertReport(UUID orderId, int version, String contentEnc, boolean critical, String correctionReason, UUID by,
			String reporterName, Instant at);

	boolean acknowledge(UUID orderId, int version, UUID by, Instant at);
}
