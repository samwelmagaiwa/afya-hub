package tz.healthcare.modules.patient.domain.repository;

import java.time.Instant;
import java.util.List;
import java.util.UUID;

import tz.healthcare.modules.patient.domain.enums.ConsentPurpose;
import tz.healthcare.modules.patient.domain.model.ConsentState;

/** Outbound port for consent records. Events are only ever added. */
public interface ConsentRepository {

	void append(UUID patientId, ConsentPurpose purpose, boolean granted, String noticeVersion, Instant at);

	/** The latest event for each purpose that has one. */
	List<ConsentState> latest(UUID patientId);
}
