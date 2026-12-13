package tz.healthcare.shared.crypto;

import java.nio.ByteBuffer;
import java.nio.charset.StandardCharsets;
import java.security.GeneralSecurityException;
import java.security.SecureRandom;
import java.util.Arrays;
import java.util.Base64;
import java.util.HashMap;
import java.util.Map;

import javax.crypto.Cipher;
import javax.crypto.Mac;
import javax.crypto.spec.GCMParameterSpec;
import javax.crypto.spec.SecretKeySpec;

/**
 * Application-level encryption for sensitive identifiers (HCP-ARCH-003 sections 6 and 9).
 *
 * <p>Encryption is AES-256-GCM with a fresh random 96-bit nonce per value. The {@code context} (for example the
 * table, column and row id) is bound in as associated data, so a ciphertext copied into another row or column
 * fails authentication instead of decrypting. The stored form is {@code keyId:base64(nonce||ciphertext||tag)}.
 * The blind index is HMAC-SHA256 under a separate key, for equality checks without decrypting.
 */
public final class FieldCipher {

	private static final int KEY_BYTES = 32;
	private static final int NONCE_BYTES = 12;
	private static final int TAG_BITS = 128;

	private final SecureRandom random = new SecureRandom();
	private final String activeKeyId;
	private final Map<String, SecretKeySpec> keys;
	private final SecretKeySpec blindKey;

	public FieldCipher(CryptoProperties properties) {
		if (properties.fieldKeys() == null || properties.fieldKeys().isEmpty()) {
			throw new IllegalStateException("afya.crypto.field-keys must define at least one key");
		}
		Map<String, SecretKeySpec> parsed = new HashMap<>();
		properties.fieldKeys().forEach((id, value) -> {
			if (id == null || !id.matches("[A-Za-z0-9_-]{1,16}")) {
				throw new IllegalStateException("Invalid encryption key id");
			}
			parsed.put(id, new SecretKeySpec(decodeKey(value, "field key " + id), "AES"));
		});
		this.activeKeyId = properties.activeKeyId();
		if (activeKeyId == null || !parsed.containsKey(activeKeyId)) {
			throw new IllegalStateException("afya.crypto.active-key-id must name a configured key");
		}
		this.keys = Map.copyOf(parsed);
		byte[] blind = decodeKey(properties.blindIndexKey(), "blind index key");
		for (SecretKeySpec k : keys.values()) {
			if (Arrays.equals(k.getEncoded(), blind)) {
				throw new IllegalStateException("The blind index key must differ from the field keys");
			}
		}
		this.blindKey = new SecretKeySpec(blind, "HmacSHA256");
	}

	public String encrypt(String plaintext, String context) {
		if (plaintext == null) {
			throw new IllegalArgumentException("Nothing to encrypt");
		}
		try {
			byte[] nonce = new byte[NONCE_BYTES];
			random.nextBytes(nonce);
			Cipher cipher = Cipher.getInstance("AES/GCM/NoPadding");
			cipher.init(Cipher.ENCRYPT_MODE, keys.get(activeKeyId), new GCMParameterSpec(TAG_BITS, nonce));
			cipher.updateAAD(context.getBytes(StandardCharsets.UTF_8));
			byte[] ciphertext = cipher.doFinal(plaintext.getBytes(StandardCharsets.UTF_8));
			ByteBuffer out = ByteBuffer.allocate(nonce.length + ciphertext.length);
			out.put(nonce).put(ciphertext);
			return activeKeyId + ":" + Base64.getEncoder().encodeToString(out.array());
		}
		catch (GeneralSecurityException ex) {
			throw new IllegalStateException("Encryption failed", ex);
		}
	}

	/** @throws IllegalStateException if the value was altered, belongs to another context or uses an unknown key */
	public String decrypt(String stored, String context) {
		try {
			int split = stored.indexOf(':');
			SecretKeySpec key = split > 0 ? keys.get(stored.substring(0, split)) : null;
			if (key == null) {
				throw new IllegalStateException("Unknown encryption key");
			}
			byte[] all = Base64.getDecoder().decode(stored.substring(split + 1));
			if (all.length < NONCE_BYTES + TAG_BITS / 8) {
				throw new IllegalStateException("Corrupt ciphertext");
			}
			Cipher cipher = Cipher.getInstance("AES/GCM/NoPadding");
			cipher.init(Cipher.DECRYPT_MODE, key, new GCMParameterSpec(TAG_BITS, Arrays.copyOfRange(all, 0, NONCE_BYTES)));
			cipher.updateAAD(context.getBytes(StandardCharsets.UTF_8));
			return new String(cipher.doFinal(all, NONCE_BYTES, all.length - NONCE_BYTES), StandardCharsets.UTF_8);
		}
		catch (GeneralSecurityException | IllegalArgumentException ex) {
			throw new IllegalStateException("Decryption failed", ex);
		}
	}

	/** Keyed hash for equality lookups. The caller normalises the value first (trim, upper case). */
	public String blindIndex(String normalised) {
		try {
			Mac mac = Mac.getInstance("HmacSHA256");
			mac.init(blindKey);
			return java.util.HexFormat.of().formatHex(mac.doFinal(normalised.getBytes(StandardCharsets.UTF_8)));
		}
		catch (GeneralSecurityException ex) {
			throw new IllegalStateException("Blind index failed", ex);
		}
	}

	private static byte[] decodeKey(String base64, String name) {
		if (base64 == null || base64.isBlank()) {
			throw new IllegalStateException("Missing " + name);
		}
		byte[] key;
		try {
			key = Base64.getDecoder().decode(base64.trim());
		}
		catch (IllegalArgumentException ex) {
			throw new IllegalStateException(name + " is not valid base64");
		}
		if (key.length != KEY_BYTES) {
			throw new IllegalStateException(name + " must be exactly 32 bytes");
		}
		boolean allSame = true;
		for (byte b : key) {
			allSame &= b == key[0];
		}
		if (allSame) {
			throw new IllegalStateException(name + " is not random");
		}
		return key;
	}
}
