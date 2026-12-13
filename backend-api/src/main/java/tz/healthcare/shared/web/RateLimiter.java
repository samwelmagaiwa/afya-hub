package tz.healthcare.shared.web;

/** Fixed-window request counter. Implementations must be safe to call from many threads and instances. */
public interface RateLimiter {

	/**
	 * Counts one request.
	 *
	 * @return true if the request is within the limit for this key and bucket in the current minute
	 * @throws RateLimiterUnavailableException if the counter store cannot be reached
	 */
	boolean tryAcquire(String bucket, String key, int limitPerMinute);

	class RateLimiterUnavailableException extends RuntimeException {

		private static final long serialVersionUID = 1L;

		public RateLimiterUnavailableException(Throwable cause) {
			super("Rate limiter unavailable", cause);
		}
	}
}
