package tz.healthcare.shared.error;

/**
 * Business-level failures with a fixed, safe client message. The message is chosen by the module and must never
 * contain personal data, identifiers of other records or internal detail.
 */
public final class DomainExceptions {

	private DomainExceptions() {
	}

	/** The resource does not exist or the caller may not know that it exists (404). */
	public static class NotFound extends RuntimeException {
		private static final long serialVersionUID = 1L;

		public NotFound(String message) {
			super(message);
		}
	}

	/** The request conflicts with the current state (409). */
	public static class Conflict extends RuntimeException {
		private static final long serialVersionUID = 1L;

		public Conflict(String message) {
			super(message);
		}
	}

	/** A business rule forbids the action although the caller is allowed to ask (422). */
	public static class RuleViolation extends RuntimeException {
		private static final long serialVersionUID = 1L;

		public RuleViolation(String message) {
			super(message);
		}
	}

	/** The caller is authenticated but not allowed to do this (403). */
	public static class Forbidden extends RuntimeException {
		private static final long serialVersionUID = 1L;

		public Forbidden(String message) {
			super(message);
		}
	}

	/** Too many attempts for a limit that the caller cannot raise (429). The message never says which limit was hit. */
	public static class TooManyRequests extends RuntimeException {
		private static final long serialVersionUID = 1L;

		private final int retryAfterSeconds;

		public TooManyRequests(int retryAfterSeconds) {
			super("Too many requests. Try again later.");
			this.retryAfterSeconds = retryAfterSeconds;
		}

		public int retryAfterSeconds() {
			return retryAfterSeconds;
		}
	}

	/** A needed outside service or feature is not available (503). */
	public static class Unavailable extends RuntimeException {
		private static final long serialVersionUID = 1L;

		public Unavailable(String message) {
			super(message);
		}
	}
}
