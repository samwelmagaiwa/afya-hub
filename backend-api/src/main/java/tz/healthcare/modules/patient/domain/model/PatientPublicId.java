package tz.healthcare.modules.patient.domain.model;

import java.security.SecureRandom;

/**
 * The public Patient ID (HCP-CLIN-002 section 14): random, non-sequential and non-secret, in the form
 * {@code PTZ-XXXXX-XXXXX}. It is a reference, never a credential, and carries no information about the person.
 * The alphabet leaves out look-alike characters (I, L, O, U) so it can be read out over a phone.
 */
public final class PatientPublicId {

	private static final String ALPHABET = "0123456789ABCDEFGHJKMNPQRSTVWXYZ";
	private static final SecureRandom RANDOM = new SecureRandom();

	private PatientPublicId() {
	}

	public static String generate() {
		StringBuilder id = new StringBuilder("PTZ-");
		for (int i = 0; i < 10; i++) {
			if (i == 5) {
				id.append('-');
			}
			id.append(ALPHABET.charAt(RANDOM.nextInt(ALPHABET.length())));
		}
		return id.toString();
	}
}
