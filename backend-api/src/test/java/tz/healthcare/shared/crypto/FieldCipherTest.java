package tz.healthcare.shared.crypto;

import static org.assertj.core.api.Assertions.assertThat;
import static org.assertj.core.api.Assertions.assertThatThrownBy;

import java.security.SecureRandom;
import java.util.Base64;
import java.util.Map;

import org.junit.jupiter.api.Test;

/** Field encryption: confidentiality, tamper detection, context binding, key rules. */
class FieldCipherTest {

	private static final SecureRandom RANDOM = new SecureRandom();

	private static String key() {
		byte[] bytes = new byte[32];
		RANDOM.nextBytes(bytes);
		return Base64.getEncoder().encodeToString(bytes);
	}

	private static FieldCipher cipher() {
		return new FieldCipher(new CryptoProperties("k1", Map.of("k1", key()), key()));
	}

	@Test
	void roundTrip_returnsTheOriginal() {
		FieldCipher c = cipher();
		assertThat(c.decrypt(c.encrypt("Asha Mwakyusa", "ctx:1"), "ctx:1")).isEqualTo("Asha Mwakyusa");
	}

	@Test
	void ciphertext_doesNotContainThePlaintext_andDiffersEachTime() {
		FieldCipher c = cipher();
		String a = c.encrypt("Asha Mwakyusa", "ctx:1");
		String b = c.encrypt("Asha Mwakyusa", "ctx:1");
		assertThat(a).doesNotContain("Asha").isNotEqualTo(b);
	}

	@Test
	void ciphertextMovedToAnotherRowOrColumn_isRefused() {
		FieldCipher c = cipher();
		String stored = c.encrypt("secret", "patients.patient_identity.full_name:row-1");
		assertThatThrownBy(() -> c.decrypt(stored, "patients.patient_identity.full_name:row-2"))
				.isInstanceOf(IllegalStateException.class);
		assertThatThrownBy(() -> c.decrypt(stored, "patients.patient_identity.phone:row-1"))
				.isInstanceOf(IllegalStateException.class);
	}

	@Test
	void alteredCiphertext_isRefused() {
		FieldCipher c = cipher();
		String stored = c.encrypt("secret", "ctx");
		int split = stored.indexOf(':');
		byte[] raw = Base64.getDecoder().decode(stored.substring(split + 1));
		raw[raw.length - 1] ^= 1;
		String tampered = stored.substring(0, split + 1) + Base64.getEncoder().encodeToString(raw);
		assertThatThrownBy(() -> c.decrypt(tampered, "ctx")).isInstanceOf(IllegalStateException.class);
	}

	@Test
	void unknownKeyIdAndGarbage_areRefused() {
		FieldCipher c = cipher();
		assertThatThrownBy(() -> c.decrypt("zz:AAAA", "ctx")).isInstanceOf(IllegalStateException.class);
		assertThatThrownBy(() -> c.decrypt("k1:not base64!!", "ctx")).isInstanceOf(IllegalStateException.class);
		assertThatThrownBy(() -> c.decrypt("k1:AAAA", "ctx")).isInstanceOf(IllegalStateException.class);
		assertThatThrownBy(() -> c.decrypt("nocolon", "ctx")).isInstanceOf(IllegalStateException.class);
	}

	@Test
	void anotherCipherWithOtherKeys_cannotDecrypt() {
		String stored = cipher().encrypt("secret", "ctx");
		assertThatThrownBy(() -> cipher().decrypt(stored, "ctx")).isInstanceOf(IllegalStateException.class);
	}

	@Test
	void rotation_oldDataStillDecrypts_newDataUsesTheNewKey() {
		String oldKey = key();
		String newKey = key();
		String blind = key();
		FieldCipher before = new FieldCipher(new CryptoProperties("k1", Map.of("k1", oldKey), blind));
		String stored = before.encrypt("secret", "ctx");
		FieldCipher after = new FieldCipher(new CryptoProperties("k2", Map.of("k1", oldKey, "k2", newKey), blind));
		assertThat(after.decrypt(stored, "ctx")).isEqualTo("secret");
		assertThat(after.encrypt("x", "ctx")).startsWith("k2:");
	}

	@Test
	void blindIndex_isStableAndKeyed() {
		FieldCipher c = cipher();
		assertThat(c.blindIndex("MCT/12345")).isEqualTo(c.blindIndex("MCT/12345")).hasSize(64);
		assertThat(c.blindIndex("MCT/12345")).isNotEqualTo(c.blindIndex("MCT/12346"));
		assertThat(cipher().blindIndex("MCT/12345")).isNotEqualTo(c.blindIndex("MCT/12345"));
	}

	@Test
	void weakOrMissingKeys_areRefusedAtStartup() {
		String good = key();
		String zeros = Base64.getEncoder().encodeToString(new byte[32]);
		String shortKey = Base64.getEncoder().encodeToString(new byte[16]);
		assertThatThrownBy(() -> new FieldCipher(new CryptoProperties("k1", Map.of("k1", zeros), good)))
				.isInstanceOf(IllegalStateException.class);
		assertThatThrownBy(() -> new FieldCipher(new CryptoProperties("k1", Map.of("k1", shortKey), good)))
				.isInstanceOf(IllegalStateException.class);
		assertThatThrownBy(() -> new FieldCipher(new CryptoProperties("k1", Map.of("k1", "%%%"), good)))
				.isInstanceOf(IllegalStateException.class);
		assertThatThrownBy(() -> new FieldCipher(new CryptoProperties("k1", Map.of("k1", good), good)))
				.as("blind index key must differ from the field key").isInstanceOf(IllegalStateException.class);
		assertThatThrownBy(() -> new FieldCipher(new CryptoProperties("k9", Map.of("k1", good), key())))
				.as("active key must exist").isInstanceOf(IllegalStateException.class);
		assertThatThrownBy(() -> new FieldCipher(new CryptoProperties("k1", Map.of(), key())))
				.isInstanceOf(IllegalStateException.class);
	}
}
