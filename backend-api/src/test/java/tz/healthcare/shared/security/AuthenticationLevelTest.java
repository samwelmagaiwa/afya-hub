package tz.healthcare.shared.security;

import static org.assertj.core.api.Assertions.assertThat;
import static org.assertj.core.api.Assertions.assertThatThrownBy;

import org.junit.jupiter.api.Test;
import org.junit.jupiter.params.ParameterizedTest;
import org.junit.jupiter.params.provider.NullSource;
import org.junit.jupiter.params.provider.ValueSource;
import org.springframework.security.oauth2.jwt.Jwt;

class AuthenticationLevelTest {

	private static Jwt jwtWith(Object acr) {
		Jwt.Builder builder = Jwt.withTokenValue("x").header("alg", "none").subject("s");
		if (acr != null) {
			builder.claim("acr", acr);
		}
		else {
			builder.claim("other", "value");
		}
		return builder.build();
	}

	@Test
	void readsTheLevelFromASingleDigit() {
		assertThat(AuthenticationLevel.of(jwtWith("0"))).isZero();
		assertThat(AuthenticationLevel.of(jwtWith("1"))).isEqualTo(1);
		assertThat(AuthenticationLevel.of(jwtWith("2"))).isEqualTo(2);
		assertThat(AuthenticationLevel.of(jwtWith("3"))).isEqualTo(3);
	}

	@ParameterizedTest
	@NullSource
	@ValueSource(strings = { "", " ", "2 ", " 2", "02", "22", "+2", "-2", "2.0", "2; 1", "two", "mfa", "silver", "٢",
			"２", "99999999999", "0x2", "2\n" })
	void anythingElseIsLevelZero_soAMalformedClaimCanNeverRaiseTheLevel(String value) {
		assertThat(AuthenticationLevel.of(jwtWith(value))).isZero();
	}

	@Test
	void aClaimThatIsNotText_isLevelZero() {
		assertThat(AuthenticationLevel.of(jwtWith(2))).isZero();
		assertThat(AuthenticationLevel.of(jwtWith(java.util.List.of("2")))).isZero();
		assertThat(AuthenticationLevel.of(jwtWith(true))).isZero();
	}

	@Test
	void theRequiredLevel_cannotBeConfiguredBelowTwoOrAbsurdlyHigh() {
		assertThat(new SecurityProperties.Mfa(null).requiredLevel()).isEqualTo(2);
		assertThat(new SecurityProperties.Mfa(3).requiredLevel()).isEqualTo(3);
		for (int bad : new int[] { 1, 0, -1, 10, Integer.MAX_VALUE, Integer.MIN_VALUE }) {
			assertThatThrownBy(() -> new SecurityProperties.Mfa(bad)).as("level " + bad)
					.isInstanceOf(IllegalArgumentException.class).hasMessageContaining("second factor");
		}
		assertThat(new SecurityProperties(null, null, null).mfa().requiredLevel()).isEqualTo(2);
	}
}
