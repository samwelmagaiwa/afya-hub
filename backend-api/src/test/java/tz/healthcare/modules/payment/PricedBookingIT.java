package tz.healthcare.modules.payment;

import static org.assertj.core.api.Assertions.assertThat;
import static org.springframework.test.web.servlet.request.MockMvcRequestBuilders.post;
import static org.springframework.test.web.servlet.result.MockMvcResultMatchers.jsonPath;
import static org.springframework.test.web.servlet.result.MockMvcResultMatchers.status;

import org.junit.jupiter.api.Test;

/** Prices on slots, the acknowledgement before booking, and the wait for payment (threat model P9, P10, D2, D3). */
class PricedBookingIT extends PaymentTestBase {

	private String publish(Clinic c, String mode, String amounts, long startMinutes) throws Exception {
		return mvc.perform(json(as(post("/api/v1/professionals/me/availability"), c.nurse()),
				"{\"facilityId\":\"%s\",\"family\":\"NURSING\",\"mode\":\"%s\",\"startsAt\":\"%s\",\"endsAt\":\"%s\",\"slotMinutes\":30%s%s}"
						.formatted(c.facility(), mode, in(startMinutes), in(startMinutes + 30),
								"HOME_VISIT".equals(mode) ? ",\"equipmentModel\":\"PROVIDER_SUPPLIED\"" : "", amounts)))
				.andReturn().getResponse().getStatus() + "";
	}

	@Test
	void theTotalMustBeAcknowledged() throws Exception {
		Clinic c = clinic();
		String patient = patient();
		String slot = pricedSlot(c, 300, 25_000);
		bookWithTotal(patient, slot, null).andExpect(status().isUnprocessableContent());
		bookWithTotal(patient, slot, 24_999L).andExpect(status().isUnprocessableContent());
		bookWithTotal(patient, slot, 0L).andExpect(status().isUnprocessableContent());
		bookWithTotal(patient, slot, 25_000L).andExpect(status().isCreated())
				.andExpect(jsonPath("$.price.totalAmount").value(25_000)).andExpect(jsonPath("$.price.currency").value("TZS"))
				.andExpect(jsonPath("$.price.platformFeeAmount").value(0)).andExpect(jsonPath("$.status").value("PENDING_PROVIDER"));
	}

	@Test
	void aFreeSlotNeedsNoFigure_andIsConfirmedAsBefore() throws Exception {
		Clinic c = clinic();
		String patient = patient();
		String slot = oneSlot(c, 300);
		bookWithTotal(patient, slot, 500L).andExpect(status().isUnprocessableContent());
		String id = read(bookWithTotal(patient, slot, null).andExpect(status().isCreated())
				.andExpect(jsonPath("$.price.totalAmount").value(0)), "$.id");
		decide(c.nurse(), id, "ACCEPT").andExpect(status().isOk()).andExpect(jsonPath("$.status").value("CONFIRMED"));
	}

	@Test
	void acceptingAPricedAppointmentWaitsForPayment() throws Exception {
		Clinic c = clinic();
		String patient = patient();
		String id = pricedBooking(c, patient, 40_000);
		decide(c.nurse(), id, "ACCEPT").andExpect(status().isOk()).andExpect(jsonPath("$.status").value("AWAITING_PAYMENT"))
				.andExpect(jsonPath("$.paymentDueAt").isNotEmpty());
		assertThat(statusOf(id)).isEqualTo("AWAITING_PAYMENT");
		assertThat(jdbc.queryForObject("select payment_due_at <= starts_at from appointments.appointments where id = ?::uuid",
				Boolean.class, id)).isTrue();
		relay.deliverPending();
		inbox(patient).andExpect(jsonPath("$.items[?(@.kind=='APPOINTMENT_PAYMENT_REQUIRED')]").isNotEmpty());
		// the patient and the provider can still cancel before paying
		mvc.perform(as(post("/api/v1/appointments/" + id + "/cancel"), patient)).andExpect(status().isOk());
		assertThat(statusOf(id)).isEqualTo("CANCELLED");
	}

	@Test
	void anUnpaidAppointmentExpiresAndFreesTheSlot() throws Exception {
		Clinic c = clinic();
		String id = awaitingPayment(c, patient(), 10_000);
		jdbc.update("update appointments.appointments set payment_due_at = now() - interval '1 minute' where id = ?::uuid", id);
		assertThat(appointmentService.expireOverdue()).isGreaterThanOrEqualTo(1);
		assertThat(statusOf(id)).isEqualTo("EXPIRED");
		assertThat(reasonOf(id)).isEqualTo("PAYMENT_NOT_MADE");
		// the slot is offered again
		String slot = jdbc.queryForObject("select slot_id::text from appointments.appointments where id = ?::uuid", String.class, id);
		bookWithTotal(patient(), slot, 10_000L).andExpect(status().isCreated());
	}

	@Test
	void aPricedAppointmentCannotBeMoved() throws Exception {
		Clinic c = clinic();
		String patient = patient();
		String id = pricedBooking(c, patient, 15_000);
		String other = pricedSlot(c, 400, 15_000);
		mvc.perform(json(as(post("/api/v1/appointments/" + id + "/reschedule"), patient), "{\"slotId\":\"" + other + "\"}")
				.header("Idempotency-Key", key())).andExpect(status().isUnprocessableContent());
		assertThat(statusOf(id)).isEqualTo("PENDING_PROVIDER");
	}

	@Test
	void hostilePricesAreRefused() throws Exception {
		Clinic c = clinic();
		long at = 300;
		for (String amounts : new String[] { ",\"serviceAmount\":-1", ",\"serviceAmount\":10000001", ",\"serviceAmount\":\"abc\"",
				",\"serviceAmount\":99999999999999999999", ",\"currency\":\"USD\"", ",\"totalAmount\":100" }) {
			String code = publish(c, "FACILITY", amounts, at);
			assertThat(code).as(amounts).isIn("400", "422");
			at += 40;
		}
		// travel and consumables belong to home visits only
		assertThat(publish(c, "FACILITY", ",\"serviceAmount\":1000,\"travelAmount\":500", at)).isEqualTo("422");
		assertThat(publish(c, "FACILITY", ",\"consumablesAmount\":500", at + 40)).isEqualTo("422");
		// the lines may add up to the limit but not beyond it
		assertThat(publish(c, "HOME_VISIT", ",\"serviceAmount\":6000000,\"travelAmount\":3000000,\"consumablesAmount\":2000000", at + 80))
				.isEqualTo("422");
		assertThat(publish(c, "HOME_VISIT", ",\"serviceAmount\":6000000,\"travelAmount\":3000000,\"consumablesAmount\":1000000", at + 120))
				.isEqualTo("201");
		assertThat(jdbc.queryForObject("select count(*) from appointments.slots where professional_id = ?::uuid and service_amount < 0",
				Long.class, c.professional())).isZero();
	}

	@Test
	void aFractionalPriceIsNotRoundedSilently() throws Exception {
		Clinic c = clinic();
		String code = publish(c, "FACILITY", ",\"serviceAmount\":1000.75", 300);
		assertThat(code).isIn("400", "422");
		assertThat(jdbc.queryForObject("select count(*) from appointments.slots where professional_id = ?::uuid", Long.class,
				c.professional())).isZero();
	}

	@Test
	void aHomeVisitPriceShowsEveryLine() throws Exception {
		Clinic c = clinic();
		assertThat(publish(c, "HOME_VISIT", ",\"serviceAmount\":20000,\"travelAmount\":5000,\"consumablesAmount\":3000", 300)).isEqualTo("201");
		mvc.perform(as(org.springframework.test.web.servlet.request.MockMvcRequestBuilders.get("/api/v1/professionals/me/availability"), c.nurse()))
				.andExpect(status().isOk()).andExpect(jsonPath("$[0].price.serviceAmount").value(20_000))
				.andExpect(jsonPath("$[0].price.travelAmount").value(5_000)).andExpect(jsonPath("$[0].price.consumablesAmount").value(3_000))
				.andExpect(jsonPath("$[0].price.totalAmount").value(28_000));
	}
}
