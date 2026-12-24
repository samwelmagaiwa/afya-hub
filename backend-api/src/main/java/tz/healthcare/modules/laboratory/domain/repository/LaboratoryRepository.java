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

	List<LabOrder> ofFacility(UUID facilityId, int limit);

	void cancel(UUID orderId, UUID by, Instant at);

	/** False if the accession number is taken. */
	boolean insertSpecimen(UUID id, UUID orderId, String accession, UUID by, Instant at);

	/** The order a specimen belongs to. */
	Optional<UUID> orderOfSpecimen(UUID specimenId);

	boolean decideSpecimen(UUID specimenId, boolean received, String reason, UUID by, Instant at);

	void insertResult(UUID orderId, UUID testId, int version, String valuesEnc, String correctionReason, UUID by, Instant at);

	boolean authorise(UUID orderId, UUID testId, int version, boolean critical, UUID by, Instant at);

	boolean acknowledge(UUID orderId, UUID testId, int version, UUID by, Instant at);
}
