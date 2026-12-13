package tz.healthcare.modules.facility;

import static org.assertj.core.api.Assertions.assertThat;
import static org.springframework.test.web.servlet.request.MockMvcRequestBuilders.post;
import static org.springframework.test.web.servlet.result.MockMvcResultMatchers.status;

import java.time.LocalDate;
import java.util.List;
import java.util.UUID;
import java.util.concurrent.Callable;
import java.util.concurrent.CountDownLatch;
import java.util.concurrent.ExecutorService;
import java.util.concurrent.Executors;
import java.util.concurrent.Future;

import org.junit.jupiter.api.Test;

/**
 * See PHASE1_THREAT_MODEL.md (idempotency): a retried create returns the original result instead of a duplicate; a
 * key belongs to its caller, expires, and cannot be replayed with a different request.
 */
class IdempotencyIT extends FacilityTestBase {

	private static String key() {
		return "k-" + UUID.randomUUID();
	}

	private long facilitiesCreatedBy(String sub) throws Exception {
		return jdbc.queryForObject("select count(*) from facilities.healthcare_facilities where created_by = ?::uuid",
				Long.class, userId(sub).toString());
	}

	@Test
	void aRetriedFacilityRegistration_returnsTheOriginal_andCreatesNoDuplicate() throws Exception {
		String sub = newSubject();
		String body = valid();
		String key = key();
		String first = read(mvc.perform(json(as(post("/api/v1/facilities"), sub), body).header("Idempotency-Key", key))
				.andExpect(status().isCreated()), "$.id");
		String second = read(mvc.perform(json(as(post("/api/v1/facilities"), sub), body).header("Idempotency-Key", key))
				.andExpect(status().isCreated()), "$.id");
		assertThat(second).isEqualTo(first);
		assertThat(facilitiesCreatedBy(sub)).isEqualTo(1);
		// without a key, nothing is deduplicated
		mvc.perform(json(as(post("/api/v1/facilities"), sub), valid())).andExpect(status().isCreated());
		assertThat(facilitiesCreatedBy(sub)).isEqualTo(2);
	}

	@Test
	void aKeyReusedWithADifferentRequest_isRefused_andCreatesNothing() throws Exception {
		String sub = newSubject();
		String key = key();
		mvc.perform(json(as(post("/api/v1/facilities"), sub), valid()).header("Idempotency-Key", key)).andExpect(status().isCreated());
		mvc.perform(json(as(post("/api/v1/facilities"), sub), valid()).header("Idempotency-Key", key))
				.andExpect(status().isUnprocessableContent());
		assertThat(facilitiesCreatedBy(sub)).isEqualTo(1);
	}

	@Test
	void aKeyBelongsToItsCaller_soAnotherUserCannotReplayOrProbeIt() throws Exception {
		String a = newSubject();
		String b = newSubject();
		String body = valid();
		String key = key();
		String idA = read(mvc.perform(json(as(post("/api/v1/facilities"), a), body).header("Idempotency-Key", key))
				.andExpect(status().isCreated()), "$.id");
		// B uses the same key and body: B gets B's own facility (here a conflict on the unique HFR id), never A's.
		var result = mvc.perform(json(as(post("/api/v1/facilities"), b), body).header("Idempotency-Key", key)).andReturn();
		assertThat(result.getResponse().getContentAsString()).doesNotContain(idA);
		assertThat(facilitiesCreatedBy(b)).isZero();
	}

	@Test
	void malformedKeysAreRefused_andAnExpiredKeyIsForgotten() throws Exception {
		String sub = newSubject();
		for (String bad : new String[] { "short", "has spaces in it!!", "x".repeat(65), "semi;colon;semi;colon" }) {
			int code = mvc.perform(json(as(post("/api/v1/facilities"), sub), valid()).header("Idempotency-Key", bad)).andReturn()
					.getResponse().getStatus();
			assertThat(code).as(bad).isIn(400, 422);
		}
		assertThat(facilitiesCreatedBy(sub)).isZero();

		String body = valid();
		String key = key();
		String first = read(mvc.perform(json(as(post("/api/v1/facilities"), sub), body).header("Idempotency-Key", key))
				.andExpect(status().isCreated()), "$.id");
		jdbc.update("update facilities.idempotency_keys set created_at = now() - interval '25 hours' where idem_key = ?", key);
		// the key has expired, so the same body is a new request; it conflicts on the unique HFR id rather than replaying
		int code = mvc.perform(json(as(post("/api/v1/facilities"), sub), body).header("Idempotency-Key", key)).andReturn()
				.getResponse().getStatus();
		assertThat(code).isEqualTo(409);
		assertThat(first).isNotNull();
	}

	@Test
	void twoSimultaneousRequestsWithOneKey_createExactlyOneFacility() throws Exception {
		String sub = newSubject();
		userId(sub);
		String body = valid();
		String key = key();
		ExecutorService pool = Executors.newFixedThreadPool(2);
		CountDownLatch go = new CountDownLatch(1);
		Callable<Integer> call = () -> {
			go.await();
			return mvc.perform(json(as(post("/api/v1/facilities"), sub), body).header("Idempotency-Key", key)).andReturn()
					.getResponse().getStatus();
		};
		Future<Integer> one = pool.submit(call);
		Future<Integer> two = pool.submit(call);
		go.countDown();
		List<Integer> codes = List.of(one.get(), two.get());
		pool.shutdown();
		assertThat(codes).allMatch(c -> c == 201 || c == 409);
		assertThat(codes).contains(201);
		assertThat(facilitiesCreatedBy(sub)).isEqualTo(1);
	}

	@Test
	void dependantCreation_isIdempotentToo() throws Exception {
		String sub = newSubject();
		mvc.perform(json(as(post("/api/v1/patients/me"), sub), """
				{"legalName":"Asha Mwakyusa","dateOfBirth":"1990-05-01","phone":"+255%d","preferredLanguage":"sw",
				 "privacyNoticeVersion":"test-1"}""".formatted(700000000L + (long) (Math.random() * 99999999))))
				.andExpect(status().isCreated());
		String body = "{\"legalName\":\"Zawadi Mwakyusa\",\"dateOfBirth\":\"" + LocalDate.now().minusYears(5)
				+ "\",\"relationship\":\"CHILD\"}";
		String key = key();
		String first = read(mvc.perform(json(as(post("/api/v1/patients/me/dependants"), sub), body).header("Idempotency-Key", key))
				.andExpect(status().isCreated()), "$.id");
		String second = read(mvc.perform(json(as(post("/api/v1/patients/me/dependants"), sub), body).header("Idempotency-Key", key))
				.andExpect(status().isCreated()), "$.id");
		assertThat(second).isEqualTo(first);
		assertThat(jdbc.queryForObject("select count(*) from patients.dependants", Long.class)).isGreaterThanOrEqualTo(1);
		mvc.perform(json(as(post("/api/v1/patients/me/dependants"), sub), body.replace("Zawadi", "Baraka")).header("Idempotency-Key", key))
				.andExpect(status().isUnprocessableContent());
		// the stored record holds only a keyed hash, never the request
		assertThat(jdbc.queryForObject("select request_hash from patients.idempotency_keys where idem_key = ?", String.class, key))
				.matches("^[0-9a-f]{64}$");
	}
}
