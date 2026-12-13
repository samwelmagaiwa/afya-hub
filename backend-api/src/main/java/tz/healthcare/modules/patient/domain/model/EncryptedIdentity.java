package tz.healthcare.modules.patient.domain.model;

/** Identity attributes as stored: ciphertext only, plus the keyed hash of the phone number. */
public record EncryptedIdentity(String legalNameEnc, String dateOfBirthEnc, String phoneEnc, String phoneBlindIndex) {
}
