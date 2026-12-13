package tz.healthcare.shared.web;

import java.time.Clock;
import java.util.List;

import org.springframework.data.redis.core.StringRedisTemplate;
import org.springframework.data.redis.core.script.DefaultRedisScript;
import org.springframework.stereotype.Component;

/**
 * Counts requests per bucket and key in Redis. The increment and the expiry are one atomic script, so a crash can
 * never leave a counter without an expiry (HCP-ARCH-003 section 31.7: every key expires). Keys hold no personal
 * data: only the bucket name, a subject or network address and the minute.
 */
@Component
class RedisRateLimiter implements RateLimiter {

	private static final DefaultRedisScript<Long> INCREMENT = new DefaultRedisScript<>("""
			local c = redis.call('INCR', KEYS[1])
			if c == 1 then redis.call('EXPIRE', KEYS[1], ARGV[1]) end
			return c
			""", Long.class);

	private final StringRedisTemplate redis;
	private final Clock clock;

	RedisRateLimiter(StringRedisTemplate redis) {
		this.redis = redis;
		this.clock = Clock.systemUTC();
	}

	@Override
	public boolean tryAcquire(String bucket, String key, int limitPerMinute) {
		long minute = clock.millis() / 60_000;
		String redisKey = "rl:" + bucket + ":" + key + ":" + minute;
		try {
			Long count = redis.execute(INCREMENT, List.of(redisKey), "120");
			return count != null && count <= limitPerMinute;
		}
		catch (RuntimeException ex) {
			throw new RateLimiterUnavailableException(ex);
		}
	}
}
