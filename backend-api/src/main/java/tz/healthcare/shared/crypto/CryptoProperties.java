package tz.healthcare.shared.crypto;

import java.util.Map;

import org.springframework.boot.context.properties.ConfigurationProperties;

/**
 * Key material, supplied only from the environment or a secrets manager (never from source). Keys are base64 of
 * exactly 32 random bytes. {@code fieldKeys} may hold several keys so keys can be rotated: new data uses
 * {@code activeKeyId}, old data still decrypts with the key id stored in its prefix.
 */
@ConfigurationProperties("afya.crypto")
public record CryptoProperties(String activeKeyId, Map<String, String> fieldKeys, String blindIndexKey) {
}
