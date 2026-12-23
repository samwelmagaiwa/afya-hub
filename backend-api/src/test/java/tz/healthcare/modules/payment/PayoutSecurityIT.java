package tz.healthcare.modules.payment;

import static org.assertj.core.api.Assertions.assertThat;
import static org.assertj.core.api.Assertions.assertThatThrownBy;
import static org.springframework.test.web.servlet.request.MockMvcRequestBuilders.get;
import static org.springframework.test.web.servlet.request.MockMvcRequestBuilders.post;
import static org.springframework.test.web.servlet.result.MockMvcResultMatchers.jsonPath;
import static org.springframework.test.web.servlet.result.MockMvcResultMatchers.status;

import java.util.UUID;

import org.junit.jupiter.api.Test;

import tz.healthcare.modules.appointment.AppointmentTestBase.Clinic;
import tz.healthcare.shared.security.Role;

/** Who may do what with payouts, and the four-eyes rule (threat model C1, C5, C13, Q4, Q9, Q12, Q13). */
class PayoutSecurityIT extends PayoutTestBase {

	private Clinic ready(long earned) throws Exception {
		Clinic c = clinic();
		earn(c, earned, 10);
		activeDestination(c.nurse(), newNumber());
		return c;
	}

	@Test
	void noOneApprovesWhatTheyReviewed() throws Exception {
		Clinic c = ready(100_000);
		String both = newSubject();
		grant(both, Role.SUPPORT_AGENT);
		grant(both, Role.PLATFORM_ADMIN);
		String id = requested(c.nurse(), 20_000);
		reviewPayout(both, id, "RECOMMEND", null).andExpect(status().isOk());
		decidePayout(both, id, "APPROVE", null).andExpect(status().isForbidden());
		decidePayout(both, id, "REJECT", "Self").andExpect(status().isForbidden());
		assertThat(payoutStatus(id)).isEqualTo("REVIEWED");
		// The database refuses it too, whatever the application does.
		assertThatThrownBy(() -> jdbc.update("update payments.payouts set status = 'APPROVED', decided_by = reviewed_by, decided_at = now() "
				+ "where id = ?::uuid", id)).isNotNull();
		// A different administrator can.
		decidePayout(admin(), id, "APPROVE", null).andExpect(status().isOk());
	}

	@Test
	void noOneProcessesTheirOwnPayout() throws Exception {
		Clinic c = ready(100_000);
		grant(c.nurse(), Role.SUPPORT_AGENT);
		grant(c.nurse(), Role.PLATFORM_ADMIN);
		String id = requested(c.nurse(), 20_000);
		reviewPayout(c.nurse(), id, "RECOMMEND", null).andExpect(status().isForbidden());
		reviewPayout(c.nurse(), id, "REJECT", "mine").andExpect(status().isForbidden());
		reviewPayout(support(), id, "RECOMMEND", null).andExpect(status().isOk());
		decidePayout(c.nurse(), id, "APPROVE", null).andExpect(status().isForbidden());
		assertThat(payoutStatus(id)).isEqualTo("REVIEWED");
		assertThatThrownBy(() -> jdbc.update("update payments.payouts set status = 'APPROVED', decided_by = requested_by, decided_at = now() "
				+ "where id = ?::uuid", id)).isNotNull();
	}

	@Test
	void onlyTheRightRolesAct() throws Exception {
		Clinic c = ready(100_000);
		String id = requested(c.nurse(), 20_000);
		String support = support();
		String admin = admin();
		String patient = patient();
		String body = "{\"decision\":\"RECOMMEND\"}";
		String decision = "{\"decision\":\"APPROVE\"}";
		// Nobody signed in.
		mvc.perform(get("/api/v1/admin/payouts")).andExpect(status().isUnauthorized());
		mvc.perform(get("/api/v1/payouts/balance")).andExpect(status().isUnauthorized());
		mvc.perform(post("/api/v1/admin/payouts/" + id + "/review").contentType("application/json").content(body)).andExpect(status().isUnauthorized());
		// A patient has no earnings, no staff routes.
		balance(patient).andExpect(status().isForbidden());
		account(patient).andExpect(status().isForbidden());
		setDestination(patient, newNumber()).andExpect(status().isForbidden());
		requestPayout(patient, 20_000, key()).andExpect(status().isForbidden());
		cancelPayout(patient, id).andExpect(status().isForbidden());
		mvc.perform(as(get("/api/v1/admin/payouts"), patient)).andExpect(status().isForbidden());
		// A professional is not staff.
		mvc.perform(as(get("/api/v1/admin/payouts"), c.nurse())).andExpect(status().isForbidden());
		reviewPayout(c.nurse(), id, "RECOMMEND", null).andExpect(status().isForbidden());
		decidePayout(c.nurse(), id, "APPROVE", null).andExpect(status().isForbidden());
		// Each staff role does only its own step.
		decidePayout(admin, id, "APPROVE", null).andExpect(status().isOk()); // allowed to call, nothing to approve yet
		assertThat(payoutStatus(id)).isEqualTo("REQUESTED");
		reviewPayout(admin, id, "RECOMMEND", null).andExpect(status().isForbidden());
		decidePayout(support, id, "APPROVE", null).andExpect(status().isForbidden());
		mvc.perform(json(as(post("/api/v1/admin/payouts/" + id + "/review"), support), body)).andExpect(status().isOk());
		mvc.perform(json(as(post("/api/v1/admin/payouts/" + id + "/decision"), support), decision)).andExpect(status().isForbidden());
		assertThat(payoutStatus(id)).isEqualTo("REVIEWED");
		// Both may read the queue.
		mvc.perform(as(get("/api/v1/admin/payouts"), support)).andExpect(status().isOk());
		mvc.perform(as(get("/api/v1/admin/payouts/" + id), admin)).andExpect(status().isOk());
		mvc.perform(as(get("/api/v1/admin/payouts/" + UUID.randomUUID()), admin)).andExpect(status().isNotFound());
		// Bad inputs on the staff routes.
		mvc.perform(as(get("/api/v1/admin/payouts?status=DROP"), support)).andExpect(status().isBadRequest());
		mvc.perform(as(get("/api/v1/admin/payouts?limit=51"), support)).andExpect(status().isBadRequest());
		mvc.perform(as(get("/api/v1/admin/payouts?offset=-1"), support)).andExpect(status().isBadRequest());
		reviewPayout(support, id, "MAYBE", null).andExpect(status().isBadRequest());
		decidePayout(admin, id, "RECOMMEND", null).andExpect(status().isBadRequest());
		decidePayout(admin, id, "APPROVE", "x".repeat(201)).andExpect(status().isBadRequest());
	}

	@Test
	void professionalsSeeOnlyTheirOwn() throws Exception {
		Clinic a = ready(100_000);
		Clinic b = ready(100_000);
		String mine = requested(a.nurse(), 20_000);
		String yours = requested(b.nurse(), 25_000);
		// Another professional can neither see nor cancel it, and the answer is the same as for something that does not exist.
		cancelPayout(b.nurse(), mine).andExpect(status().isNotFound());
		cancelPayout(b.nurse(), UUID.randomUUID().toString()).andExpect(status().isNotFound());
		assertThat(payoutStatus(mine)).isEqualTo("REQUESTED");
		mvc.perform(as(get("/api/v1/payouts"), b.nurse())).andExpect(status().isOk()).andExpect(jsonPath("$.items.length()").value(1))
				.andExpect(jsonPath("$.items[0].id").value(yours));
		mvc.perform(as(get("/api/v1/payouts"), a.nurse())).andExpect(jsonPath("$.items.length()").value(1))
				.andExpect(jsonPath("$.items[0].id").value(mine));
		// Their destinations are separate too.
		String body = account(a.nurse()).andReturn().getResponse().getContentAsString();
		String theirs = account(b.nurse()).andReturn().getResponse().getContentAsString();
		assertThat(body).isNotEqualTo(theirs);
		// No route takes a professional's id, so there is nothing to forge.
		mvc.perform(as(get("/api/v1/payouts?professionalId=" + UUID.randomUUID()), a.nurse())).andExpect(status().isOk())
				.andExpect(jsonPath("$.items.length()").value(1));
	}

	@Test
	void aSuspendedProfessionalCannotMoveMoneyButCanCancel() throws Exception {
		Clinic c = ready(100_000);
		String id = requested(c.nurse(), 20_000);
		// The profile is suspended: the professional is no longer shown to the public.
		jdbc.update("update professionals.professional_profiles set profile_status = 'SUSPENDED' where id = ?::uuid", c.professional());
		setDestination(c.nurse(), newNumber()).andExpect(status().isForbidden());
		requestPayout(c.nurse(), 10_000, key()).andExpect(status().isForbidden());
		balance(c.nurse()).andExpect(status().isOk());
		cancelPayout(c.nurse(), id).andExpect(status().isOk()).andExpect(jsonPath("$.status").value("CANCELLED"));
	}
}
