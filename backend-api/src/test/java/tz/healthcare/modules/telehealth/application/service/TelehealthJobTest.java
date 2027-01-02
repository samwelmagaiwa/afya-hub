package tz.healthcare.modules.telehealth.application.service;

import static org.assertj.core.api.Assertions.assertThat;
import static org.junit.jupiter.api.Assertions.assertTimeoutPreemptively;
import static org.mockito.Mockito.mock;
import static org.mockito.Mockito.when;

import java.time.Duration;
import java.util.concurrent.CountDownLatch;
import java.util.concurrent.TimeUnit;
import java.util.concurrent.atomic.AtomicInteger;

import org.junit.jupiter.api.Test;

/** Removal orders wait on the video provider, so they must never hold the thread every timed job shares. */
class TelehealthJobTest {

	private final SessionMaintenance maintenance = mock(SessionMaintenance.class);
	private final TelehealthJob job = new TelehealthJob(maintenance, new TelehealthProperties(null, null, null, null));

	@Test
	void aProviderThatDoesNotAnswer_holdsUpNeitherTheTimerNorStartsASecondSender() throws Exception {
		var started = new CountDownLatch(1);
		var answer = new CountDownLatch(1);
		var runs = new AtomicInteger();
		when(maintenance.deliverRevocations()).thenAnswer(call -> {
			runs.incrementAndGet();
			started.countDown();
			answer.await(30, TimeUnit.SECONDS);
			return 0;
		});

		assertTimeoutPreemptively(Duration.ofSeconds(5), () -> {
			job.revoke();
			assertThat(started.await(5, TimeUnit.SECONDS)).isTrue();
			job.revoke();
		});
		assertThat(runs).hasValue(1);

		// Once the provider has answered, a later tick sends again.
		answer.countDown();
		long giveUp = System.nanoTime() + Duration.ofSeconds(5).toNanos();
		while (runs.get() < 2 && System.nanoTime() < giveUp) {
			job.revoke();
			Thread.sleep(10);
		}
		assertThat(runs.get()).isGreaterThanOrEqualTo(2);
	}
}
