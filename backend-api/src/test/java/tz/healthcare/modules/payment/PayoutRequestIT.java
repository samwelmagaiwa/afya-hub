package tz.healthcare.modules.payment;

import static org.assertj.core.api.Assertions.assertThat;
import static org.springframework.test.web.servlet.result.MockMvcResultMatchers.jsonPath;
import static org.springframework.test.web.servlet.result.MockMvcResultMatchers.status;

import java.util.ArrayList;
import java.util.List;
import java.util.concurrent.Callable;
import java.util.concurrent.ExecutorService;
import java.util.concurrent.Executors;
import java.util.concurrent.Future;

import org.junit.jupiter.api.Test;

import tz.healthcare.modules.appointment.AppointmentTestBase.Clinic;

/** Asking for a payout: limits, one at a time, no double spending (threat model C3, Q1). */
class PayoutRequestIT extends PayoutTestBase {

	private Clinic ready(long earned) throws Exception {
		Clinic c = clinic();
		earn(c, earned, 10);
		activeDestination(c.nurse(), newNumber());
		return c;
	}

	@Test
	void aRequestIsRecordedOnceAndRepeatsReturnTheSame() throws Exception {
		Clinic c = ready(100_000);
		String key = key();
		String id = read(requestPayout(c.nurse(), 30_000, key).andExpect(status().isCreated()).andExpect(jsonPath("$.status").value("REQUESTED"))
				.andExpect(jsonPath("$.amount").value(30_000)).andExpect(jsonPath("$.currency").value("TZS")), "$.id");
		String again = read(requestPayout(c.nurse(), 30_000, key).andExpect(status().isCreated()), "$.id");
		assertThat(again).isEqualTo(id);
		assertThat(payoutCount(c.nurse())).isEqualTo(1);
		// The same key for another amount is a mistake, not a second payout.
		requestPayout(c.nurse(), 31_000, key).andExpect(status().is4xxClientError());
		assertThat(payoutCount(c.nurse())).isEqualTo(1);
		balance(c.nurse()).andExpect(jsonPath("$.committedAmount").value(30_000)).andExpect(jsonPath("$.payoutOpen").value(true));
		// Only one is open at a time.
		requestPayout(c.nurse(), 10_000, key()).andExpect(status().isUnprocessableContent());
		// Cancelling frees the money and the slot, and repeating the cancel is harmless.
		cancelPayout(c.nurse(), id).andExpect(status().isOk()).andExpect(jsonPath("$.status").value("CANCELLED"));
		cancelPayout(c.nurse(), id).andExpect(status().isOk()).andExpect(jsonPath("$.status").value("CANCELLED"));
		balance(c.nurse()).andExpect(jsonPath("$.committedAmount").value(0)).andExpect(jsonPath("$.payoutOpen").value(false));
		requested(c.nurse(), 10_000);
	}

	@Test
	void parallelRequestsCannotSpendTheBalanceTwice() throws Exception {
		Clinic c = clinic();
		String payment = earn(c, 100_000, 10);
		long owed = ledgerSum(payment, "credit", "PAYABLE_PROVIDER");
		activeDestination(c.nurse(), newNumber());
		ExecutorService pool = Executors.newFixedThreadPool(8);
		try {
			List<Future<Integer>> results = new ArrayList<>();
			for (int i = 0; i < 8; i++) {
				String key = key();
				Callable<Integer> call = () -> requestPayout(c.nurse(), owed - 1_000, key).andReturn().getResponse().getStatus();
				results.add(pool.submit(call));
			}
			int created = 0;
			for (Future<Integer> f : results) {
				int code = f.get();
				assertThat(code).isIn(201, 409, 422);
				created += code == 201 ? 1 : 0;
			}
			assertThat(created).isEqualTo(1);
		}
		finally {
			pool.shutdownNow();
		}
		assertThat(payoutCount(c.nurse())).isEqualTo(1);
		// Parallel retries with the same key also make one.
		Clinic d = ready(100_000);
		String key = key();
		ExecutorService pool2 = Executors.newFixedThreadPool(6);
		try {
			List<Future<Integer>> results = new ArrayList<>();
			for (int i = 0; i < 6; i++) {
				Callable<Integer> call = () -> requestPayout(d.nurse(), 20_000, key).andReturn().getResponse().getStatus();
				results.add(pool2.submit(call));
			}
			for (Future<Integer> f : results) {
				f.get();
			}
		}
		finally {
			pool2.shutdownNow();
		}
		assertThat(payoutCount(d.nurse())).isEqualTo(1);
	}

	@Test
	void hostileRequestsAreRefused() throws Exception {
		Clinic c = ready(100_000);
		for (Object bad : List.of(0, -5, 9_999, 5_000_001, 20_000.5, "\"abc\"", "null", "true", "[]", "{}", "1e7", 10_000_000_000L,
				"\"; drop table payments.payouts\"")) {
			requestPayout(c.nurse(), bad, key()).andExpect(status().is4xxClientError());
		}
		// More than is available, by one shilling.
		long available = jdbc.queryForObject("select coalesce(sum(credit - debit), 0) from payments.ledger_entries where account_code = 'PAYABLE_PROVIDER' "
				+ "and owner_ref = (select professional_id from payments.payout_accounts where user_id = ?::uuid)", Long.class, userId(c.nurse()).toString());
		requestPayout(c.nurse(), available + 1, key()).andExpect(status().isUnprocessableContent());
		// No key, an empty key, a key with bad characters or too long.
		requestPayout(c.nurse(), 20_000, null).andExpect(status().is4xxClientError());
		requestPayout(c.nurse(), 20_000, "").andExpect(status().is4xxClientError());
		requestPayout(c.nurse(), 20_000, "bad key!").andExpect(status().is4xxClientError());
		requestPayout(c.nurse(), 20_000, "k".repeat(65)).andExpect(status().is4xxClientError());
		// Unknown fields are refused; so is a body that tries to name another professional or a state.
		mvc.perform(json(as(org.springframework.test.web.servlet.request.MockMvcRequestBuilders.post("/api/v1/payouts"), c.nurse()),
				"{\"amount\":20000,\"professionalId\":\"" + java.util.UUID.randomUUID() + "\",\"status\":\"APPROVED\"}")
				.header("Idempotency-Key", key())).andExpect(status().isBadRequest());
		assertThat(payoutCount(c.nurse())).isZero();
		// Without a destination nothing can be asked for.
		Clinic noDestination = clinic();
		earn(noDestination, 100_000, 10);
		requestPayout(noDestination.nurse(), 20_000, key()).andExpect(status().isUnprocessableContent());
	}

	@Test
	void moneyStillInHoldCannotBeAskedFor() throws Exception {
		Clinic c = clinic();
		earn(c, 100_000, 3);
		activeDestination(c.nurse(), newNumber());
		requestPayout(c.nurse(), 20_000, key()).andExpect(status().isUnprocessableContent());
		balance(c.nurse()).andExpect(jsonPath("$.availableAmount").value(0)).andExpect(jsonPath("$.destinationReady").value(true));
	}
}
