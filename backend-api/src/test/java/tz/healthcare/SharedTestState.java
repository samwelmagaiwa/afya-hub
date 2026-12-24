package tz.healthcare;

import java.util.concurrent.atomic.AtomicInteger;

/** What tests share when they share a database and a clock. */
public final class SharedTestState {

	private static final AtomicInteger REGISTRATION = new AtomicInteger(100_000);

	private static final long WINDOW_MILLIS = 60_000;

	/** Longer than any counting loop takes, with room for a slow build machine. */
	private static final long ROOM_MILLIS = 15_000;

	private SharedTestState() {
	}

	/**
	 * A professional registration number no other test has used. A random one repeats now and then, the second
	 * verification is then refused, and the test fails far from the cause.
	 */
	public static int nextRegistrationNumber() {
		return REGISTRATION.incrementAndGet();
	}

	/**
	 * Rate limits count per clock minute. A test that counts refusals calls this first, so that its requests do not
	 * fall into two minutes and stay under the limit in both.
	 */
	public static void awaitRoomInRateLimitWindow() throws InterruptedException {
		long left = WINDOW_MILLIS - System.currentTimeMillis() % WINDOW_MILLIS;
		if (left < ROOM_MILLIS) {
			Thread.sleep(left + 200);
		}
	}
}
