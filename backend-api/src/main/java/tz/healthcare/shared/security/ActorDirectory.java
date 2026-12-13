package tz.healthcare.shared.security;

/**
 * Outbound port implemented by the identity module: turns a verified token subject into the platform's view of
 * the caller. The first request of a new subject creates an account with no roles (deny by default).
 */
public interface ActorDirectory {

	/**
	 * @throws AccountDisabledException if the account is suspended
	 */
	Actor resolve(String subject);

	/** Thrown for a suspended account. The caller sees a plain 401, never the reason. */
	class AccountDisabledException extends RuntimeException {

		private static final long serialVersionUID = 1L;

		public AccountDisabledException() {
			super("Account is not active");
		}
	}
}
