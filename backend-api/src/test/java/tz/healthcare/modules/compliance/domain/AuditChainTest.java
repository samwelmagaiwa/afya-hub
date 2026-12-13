package tz.healthcare.modules.compliance.domain;

import static org.assertj.core.api.Assertions.assertThat;

import java.time.Instant;
import java.util.UUID;

import org.junit.jupiter.api.Test;

import tz.healthcare.modules.compliance.domain.model.AuditChain;

/** The audit hash chain: any change to any field, or to the order, changes the hash. */
class AuditChainTest {

	private static final UUID ID = UUID.fromString("00000000-0000-0000-0000-000000000001");
	private static final UUID ACTOR = UUID.fromString("00000000-0000-0000-0000-0000000000a1");
	private static final Instant AT = Instant.parse("2026-01-01T10:00:00.123456Z");

	private static String hash(String prev, String action, String details) {
		return AuditChain.hash(prev, ID, AT, ACTOR, action, "SUCCESS", "patient", "p1", null, "corr-1234", details);
	}

	@Test
	void sameInput_givesTheSameHash() {
		assertThat(hash(AuditChain.GENESIS, "PATIENT_REGISTERED", "{}"))
				.isEqualTo(hash(AuditChain.GENESIS, "PATIENT_REGISTERED", "{}")).hasSize(64);
	}

	@Test
	void changingAnyField_changesTheHash() {
		String base = hash(AuditChain.GENESIS, "PATIENT_REGISTERED", "{}");
		assertThat(hash(AuditChain.GENESIS, "PATIENT_REGISTERED", "{\"a\":\"b\"}")).isNotEqualTo(base);
		assertThat(hash(AuditChain.GENESIS, "PATIENT_VIEWED", "{}")).isNotEqualTo(base);
		assertThat(hash("1".repeat(64), "PATIENT_REGISTERED", "{}")).isNotEqualTo(base);
		assertThat(AuditChain.hash(AuditChain.GENESIS, ID, AT.plusNanos(1000), ACTOR, "PATIENT_REGISTERED", "SUCCESS",
				"patient", "p1", null, "corr-1234", "{}")).isNotEqualTo(base);
		assertThat(AuditChain.hash(AuditChain.GENESIS, ID, AT, null, "PATIENT_REGISTERED", "SUCCESS", "patient", "p1",
				null, "corr-1234", "{}")).isNotEqualTo(base);
	}

	@Test
	void fieldBoundaries_cannotBeShifted() {
		// "ab" + "c" must not hash like "a" + "bc": every field is length-prefixed.
		String a = AuditChain.hash(AuditChain.GENESIS, ID, AT, ACTOR, "ab", "c", null, null, null, null, "{}");
		String b = AuditChain.hash(AuditChain.GENESIS, ID, AT, ACTOR, "a", "bc", null, null, null, null, "{}");
		assertThat(a).isNotEqualTo(b);
	}

	@Test
	void nullAndEmpty_areDifferent() {
		String a = AuditChain.hash(AuditChain.GENESIS, ID, AT, ACTOR, "ACTION", "SUCCESS", null, null, null, null, "{}");
		String b = AuditChain.hash(AuditChain.GENESIS, ID, AT, ACTOR, "ACTION", "SUCCESS", "", null, null, null, "{}");
		assertThat(a).isNotEqualTo(b);
	}

	@Test
	void timePrecisionBeyondMicroseconds_doesNotMatter() {
		// The database keeps microseconds; the value read back must hash like the value written.
		String written = AuditChain.hash(AuditChain.GENESIS, ID, Instant.parse("2026-01-01T10:00:00.123456789Z"), ACTOR,
				"A1B", "SUCCESS", null, null, null, null, "{}");
		String readBack = AuditChain.hash(AuditChain.GENESIS, ID, Instant.parse("2026-01-01T10:00:00.123456Z"), ACTOR,
				"A1B", "SUCCESS", null, null, null, null, "{}");
		assertThat(written).isEqualTo(readBack);
	}

	@Test
	void anEvent_keepsOnlyMicrosecondPrecision_soTheStoredTimeHashesLikeTheOriginal() {
		var event = new tz.healthcare.modules.compliance.domain.model.NewAuditEvent(ID,
				Instant.parse("2026-01-01T10:00:00.123456789Z"), ACTOR, "ACTION_X", "SUCCESS", null, null, null, null, "{}");
		assertThat(event.occurredAt()).isEqualTo(Instant.parse("2026-01-01T10:00:00.123456Z"));
	}
}
