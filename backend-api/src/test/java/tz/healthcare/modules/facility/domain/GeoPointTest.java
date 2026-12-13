package tz.healthcare.modules.facility.domain;

import static org.assertj.core.api.Assertions.assertThat;
import static org.assertj.core.api.Assertions.assertThatThrownBy;

import org.junit.jupiter.api.Test;

import tz.healthcare.modules.facility.domain.model.GeoPoint;
import tz.healthcare.shared.error.DomainExceptions.RuleViolation;

/** Facility coordinates must be real positions inside Tanzania (HCP-ARCH-003 section 9). */
class GeoPointTest {

	@Test
	void dodomaAndDarEsSalaamAndZanzibar_areAccepted() {
		assertThat(new GeoPoint(-6.17, 35.74)).isNotNull();
		assertThat(new GeoPoint(-6.79, 39.21)).isNotNull();
		assertThat(new GeoPoint(-6.16, 39.19)).isNotNull();
	}

	@Test
	void swappedZeroOutsideAndNonFiniteValues_areRefused() {
		double[][] bad = { { 35.74, -6.17 }, { 0, 0 }, { 51.5, -0.12 }, { Double.NaN, 35 }, { -6, Double.POSITIVE_INFINITY },
				{ -90, 180 } };
		for (double[] p : bad) {
			assertThatThrownBy(() -> new GeoPoint(p[0], p[1])).isInstanceOf(RuleViolation.class);
		}
	}
}
