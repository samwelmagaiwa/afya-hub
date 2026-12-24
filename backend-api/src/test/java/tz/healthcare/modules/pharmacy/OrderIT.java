package tz.healthcare.modules.pharmacy;

import static org.assertj.core.api.Assertions.assertThat;
import static org.springframework.test.web.servlet.request.MockMvcRequestBuilders.get;
import static org.springframework.test.web.servlet.request.MockMvcRequestBuilders.post;
import static org.springframework.test.web.servlet.request.MockMvcRequestBuilders.put;
import static org.springframework.test.web.servlet.result.MockMvcResultMatchers.jsonPath;
import static org.springframework.test.web.servlet.result.MockMvcResultMatchers.status;

import java.util.ArrayList;
import java.util.List;
import java.util.UUID;
import java.util.concurrent.Callable;
import java.util.concurrent.Executors;

import org.junit.jupiter.api.Test;
import org.springframework.test.web.servlet.ResultActions;

/** Orders, the holding of stock and the handover (PHASE6C). */
class OrderIT extends MedicineTestBase {

	private record Shelf(Counter counter, String medicine, String batch) {
	}

	/** A pharmacy with this many packs of a medicine that needs no prescription. */
	private Shelf shelf(int packs) throws Exception {
		Counter c = counter();
		String medicine = listedFrom(entry(uniqueName(), false, false));
		String batch = "B-" + UUID.randomUUID().toString().substring(0, 8).toUpperCase();
		stock(c.owner(), c.facility(), stockBody(medicine, batch, LATER, packs, 4000)).andExpect(status().isOk());
		return new Shelf(c, medicine, batch);
	}

	private static String orderBody(String facility, String medicine, int packs) {
		return "{\"facilityId\":\"%s\",\"fulfilment\":\"PICKUP\",\"lines\":[{\"medicineId\":\"%s\",\"quantity\":%d}]}"
				.formatted(facility, medicine, packs);
	}

	private ResultActions place(String patient, String body, String key) throws Exception {
		return mvc.perform(json(as(post("/api/v1/pharmacy-orders"), patient), body).header("Idempotency-Key", key));
	}

	private String placed(String patient, Shelf s, int packs) throws Exception {
		return read(place(patient, orderBody(s.counter().facility(), s.medicine(), packs), UUID.randomUUID().toString())
				.andExpect(status().isCreated()), "$.id");
	}

	private ResultActions act(String sub, String order, String step, String body) throws Exception {
		var request = as(post("/api/v1/pharmacy-orders/" + order + "/" + step), sub);
		return mvc.perform(body == null ? request : json(request, body));
	}

	private ResultActions accept(Shelf s, String order, int packs) throws Exception {
		return act(s.counter().pharmacist(), order, "decision", "{\"lines\":[{\"line\":1,\"quantity\":" + packs + "}]}");
	}

	private ResultActions mine(String patient, String order) throws Exception {
		return mvc.perform(as(get("/api/v1/patients/me/pharmacy-orders/" + order), patient));
	}

	private ResultActions handover(Shelf s, String order, String code) throws Exception {
		return act(s.counter().pharmacist(), order, "handover", "{\"code\":\"" + code + "\"}");
	}

	private String confirmed(String patient, Shelf s, String order, int packs) throws Exception {
		accept(s, order, packs).andExpect(status().isOk());
		return read(act(patient, order, "confirmation", null).andExpect(status().isOk()), "$.handoverCode");
	}

	private int packsOnShelf(Shelf s) {
		return jdbc.queryForObject("select quantity from pharmacy.stock where facility_id = ?::uuid and medicine_id = ?::uuid",
				Integer.class, s.counter().facility(), s.medicine());
	}

	/** Moves an order into the past. The tables are append-only, so the test lifts the trigger to do it. */
	private void age(String order, int hours) {
		for (String table : new String[] { "orders", "order_events", "reservations" }) {
			jdbc.execute("alter table pharmacy." + table + " disable trigger " + table + "_no_change");
		}
		jdbc.update("update pharmacy.orders set created_at = created_at - (?::int * interval '1 hour') where id = ?::uuid",
				hours, order);
		jdbc.update("update pharmacy.order_events set recorded_at = recorded_at - (?::int * interval '1 hour') "
				+ "where order_id = ?::uuid", hours, order);
		jdbc.update("update pharmacy.reservations set expires_at = expires_at - (?::int * interval '1 hour') "
				+ "where order_id = ?::uuid", hours, order);
		for (String table : new String[] { "orders", "order_events", "reservations" }) {
			jdbc.execute("alter table pharmacy." + table + " enable trigger " + table + "_no_change");
		}
	}

	@Test
	void anOrderIsPlacedAcceptedConfirmedAndHandedOver() throws Exception {
		Shelf s = shelf(5);
		String patient = patient();
		String order = read(place(patient, orderBody(s.counter().facility(), s.medicine(), 2), UUID.randomUUID().toString())
				.andExpect(status().isCreated()).andExpect(jsonPath("$.status").value("SUBMITTED"))
				.andExpect(jsonPath("$.totalTzs").doesNotExist()), "$.id");

		mvc.perform(as(get("/api/v1/pharmacies/" + s.counter().facility() + "/orders"), s.counter().pharmacist()))
				.andExpect(status().isOk()).andExpect(jsonPath("$.items[0].id").value(order))
				.andExpect(jsonPath("$.items[0].patientId").exists()).andExpect(jsonPath("$.items[0].handoverCode").doesNotExist());
		accept(s, order, 2).andExpect(status().isOk()).andExpect(jsonPath("$.status").value("ACCEPTED"))
				.andExpect(jsonPath("$.totalTzs").value(8000));
		String code = read(act(patient, order, "confirmation", null).andExpect(status().isOk())
				.andExpect(jsonPath("$.status").value("CONFIRMED")), "$.handoverCode");
		assertThat(code).matches("[0-9]{6}");
		assertThat(jdbc.queryForObject("select code_enc from pharmacy.order_codes where order_id = ?::uuid", String.class,
				order)).doesNotContain(code);
		act(s.counter().pharmacist(), order, "ready", null).andExpect(status().isOk())
				.andExpect(jsonPath("$.handoverCode").doesNotExist());

		handover(s, order, code).andExpect(status().isOk()).andExpect(jsonPath("$.status").value("COMPLETED"));

		assertThat(packsOnShelf(s)).isEqualTo(3);
		mine(patient, order).andExpect(jsonPath("$.status").value("COMPLETED")).andExpect(jsonPath("$.handoverCode").doesNotExist());
		handover(s, order, code).andExpect(status().isUnprocessableEntity());
		assertThat(packsOnShelf(s)).isEqualTo(3);
	}

	@Test
	void anOrderIsSeenOnlyByItsPatientAndItsPharmacy() throws Exception {
		Shelf s = shelf(5);
		Counter other = counter();
		String patient = patient();
		String order = placed(patient, s, 1);

		mvc.perform(get("/api/v1/patients/me/pharmacy-orders")).andExpect(status().isUnauthorized());
		String stranger = patient();
		mine(stranger, order).andExpect(status().isNotFound());
		act(stranger, order, "cancellation", null).andExpect(status().isNotFound());
		act(stranger, order, "confirmation", null).andExpect(status().isNotFound());
		for (String who : new String[] { other.pharmacist(), s.counter().owner(), patient }) {
			mvc.perform(as(get("/api/v1/pharmacy-orders/" + order + "/review"), who)).andExpect(status().isNotFound());
			act(who, order, "decision", "{\"rejectionReason\":\"OTHER\"}").andExpect(status().isNotFound());
			mvc.perform(as(get("/api/v1/pharmacies/" + s.counter().facility() + "/orders"), who))
					.andExpect(status().isNotFound());
		}
		mine(patient, order).andExpect(jsonPath("$.status").value("SUBMITTED"));
	}

	@Test
	void aPrescriptionMedicineNeedsAPrescriptionAndADispensing() throws Exception {
		Counter c = counter();
		Script script = script();
		String medicine = listed(uniqueName(), false);
		stock(c.owner(), c.facility(), stockBody(medicine, "RX-1", LATER, 5, 9000)).andExpect(status().isOk());
		Shelf s = new Shelf(c, medicine, "RX-1");

		place(script.patient(), orderBody(c.facility(), medicine, 1), UUID.randomUUID().toString())
				.andExpect(status().isUnprocessableEntity());
		String share = shared(script, c);
		String body = orderBody(c.facility(), medicine, 1).replaceFirst("\\{", "{\"shareId\":\"" + share + "\",");
		place(patient(), body, UUID.randomUUID().toString()).andExpect(status().isUnprocessableEntity());
		String order = read(place(script.patient(), body, UUID.randomUUID().toString()).andExpect(status().isCreated()), "$.id");
		// A second open order on the same prescription would ride on one dispensing.
		place(script.patient(), body, UUID.randomUUID().toString()).andExpect(status().isUnprocessableEntity());
		String code = confirmed(script.patient(), s, order, 1);

		handover(s, order, code).andExpect(status().isUnprocessableEntity());
		dispense(c.pharmacist(), share, dispensing(line(1, 1, "RX-1", LATER))).andExpect(status().isCreated());
		handover(s, order, code).andExpect(status().isOk());
	}

	@Test
	void stockHeldForOneOrderCannotBeTakenByAnother_untilItIsReleased() throws Exception {
		Shelf s = shelf(1);
		String first = patient();
		String second = patient();
		String one = placed(first, s, 1);
		String two = placed(second, s, 1);
		accept(s, one, 1).andExpect(status().isOk());
		accept(s, two, 1).andExpect(status().isOk());

		act(first, one, "confirmation", null).andExpect(status().isOk());
		act(second, two, "confirmation", null).andExpect(status().isUnprocessableEntity());
		mvc.perform(as(get("/api/v1/medicines/" + s.medicine() + "/availability").param("lat", "-6.79").param("lon", "39.21"),
				second)).andExpect(jsonPath("$.items.length()").value(0));
		assertThat(jdbc.queryForObject("select count(*) from pharmacy.order_codes where order_id = ?::uuid", Integer.class, two))
				.isZero();

		act(first, one, "cancellation", null).andExpect(status().isOk());
		act(second, two, "confirmation", null).andExpect(status().isOk());
	}

	@Test
	void twoConfirmationsAtOnce_holdTheLastPackOnce() throws Exception {
		Shelf s = shelf(1);
		List<Callable<Integer>> calls = new ArrayList<>();
		for (int i = 0; i < 2; i++) {
			String patient = patient();
			String order = placed(patient, s, 1);
			accept(s, order, 1).andExpect(status().isOk());
			calls.add(() -> act(patient, order, "confirmation", null).andReturn().getResponse().getStatus());
		}
		try (var pool = Executors.newFixedThreadPool(2)) {
			var codes = new ArrayList<Integer>();
			for (var future : pool.invokeAll(calls)) {
				codes.add(future.get());
			}
			assertThat(codes).containsExactlyInAnyOrder(200, 422);
		}
		assertThat(jdbc.queryForObject("select coalesce(sum(quantity), 0) from pharmacy.reservations where medicine_id = ?::uuid",
				Integer.class, s.medicine())).isEqualTo(1);
	}

	@Test
	void anUnansweredOrderLapses_andAHeldOneExpiresAndReleasesItsStock() throws Exception {
		Shelf s = shelf(1);
		String first = patient();
		String unanswered = placed(first, s, 1);
		age(unanswered, 49);
		mine(first, unanswered).andExpect(jsonPath("$.status").value("LAPSED")).andExpect(jsonPath("$.respondBy").doesNotExist());
		accept(s, unanswered, 1).andExpect(status().isUnprocessableEntity());

		String order = placed(first, s, 1);
		String code = confirmed(first, s, order, 1);
		age(order, 25);
		mine(first, order).andExpect(jsonPath("$.status").value("EXPIRED"));
		handover(s, order, code).andExpect(status().isUnprocessableEntity());

		String second = patient();
		confirmed(second, s, placed(second, s, 1), 1);
	}

	@Test
	void fiveWrongCodesCloseTheHandover_evenToTheRightOne() throws Exception {
		Shelf s = shelf(3);
		String patient = patient();
		String order = placed(patient, s, 1);
		String code = confirmed(patient, s, order, 1);
		String wrong = code.equals("000000") ? "000001" : "000000";

		for (int i = 0; i < 5; i++) {
			handover(s, order, wrong).andExpect(status().isUnprocessableEntity());
		}
		assertThat(jdbc.queryForObject("select count(*) from pharmacy.order_code_failures where order_id = ?::uuid",
				Integer.class, order)).isEqualTo(5);
		handover(s, order, code).andExpect(status().isUnprocessableEntity());
		handover(s, order, "12").andExpect(status().isBadRequest());
		assertThat(packsOnShelf(s)).isEqualTo(3);
	}

	@Test
	void aBatchRecalledAfterItWasHeldIsNotHandedOver() throws Exception {
		Shelf s = shelf(2);
		String patient = patient();
		String order = placed(patient, s, 1);
		String code = confirmed(patient, s, order, 1);

		mvc.perform(json(as(post("/api/v1/admin/medicines/" + s.medicine() + "/recalls"), reviewerSubject()),
				"{\"batchNumber\":\"" + s.batch() + "\"}")).andExpect(status().isNoContent());

		handover(s, order, code).andExpect(status().isUnprocessableEntity());
		assertThat(packsOnShelf(s)).isEqualTo(2);
	}

	@Test
	void aPersonHasAtMostFiveOpenOrders_andARepeatedRequestMakesOne() throws Exception {
		Shelf s = shelf(9);
		String patient = patient();
		String body = orderBody(s.counter().facility(), s.medicine(), 1);
		String first = read(place(patient, body, "replay-key-0001").andExpect(status().isCreated()), "$.id");
		assertThat(read(place(patient, body, "replay-key-0001").andExpect(status().isCreated()), "$.id")).isEqualTo(first);
		place(patient, orderBody(s.counter().facility(), s.medicine(), 2), "replay-key-0001")
				.andExpect(status().isUnprocessableEntity());
		mvc.perform(json(as(post("/api/v1/pharmacy-orders"), patient), body)).andExpect(status().isUnprocessableEntity());

		for (int i = 0; i < 4; i++) {
			placed(patient, s, 1);
		}
		place(patient, body, UUID.randomUUID().toString()).andExpect(status().isUnprocessableEntity());
		act(patient, first, "cancellation", null).andExpect(status().isOk());
		placed(patient, s, 1);
	}

	@Test
	void aDeliveryAddressIsEncryptedAndGoneOnceTheOrderIsOver() throws Exception {
		Shelf s = shelf(3);
		String patient = patient();
		String body = """
				{"facilityId":"%s","fulfilment":"DELIVERY","address":"House 7, Mikocheni B","phone":"+255712000111",
				 "lines":[{"medicineId":"%s","quantity":1}]}""".formatted(s.counter().facility(), s.medicine());
		place(patient, body, UUID.randomUUID().toString()).andExpect(status().isUnprocessableEntity());
		mvc.perform(json(as(put("/api/v1/facilities/" + s.counter().facility() + "/services"), s.counter().owner()),
				"{\"services\":[{\"family\":\"PHARMACY\",\"modes\":[\"FACILITY\",\"HOME_VISIT\"]}]}")).andExpect(status().isOk());

		String order = read(place(patient, body, UUID.randomUUID().toString()).andExpect(status().isCreated()), "$.id");

		assertThat(jdbc.queryForObject("select delivery_enc from pharmacy.orders where id = ?::uuid", String.class, order))
				.doesNotContain("Mikocheni").doesNotContain("712000111");
		mvc.perform(as(get("/api/v1/pharmacy-orders/" + order + "/review"), s.counter().pharmacist()))
				.andExpect(jsonPath("$.delivery.address").value("House 7, Mikocheni B"));
		act(patient, order, "cancellation", null).andExpect(status().isOk()).andExpect(jsonPath("$.delivery").doesNotExist());
		mvc.perform(as(get("/api/v1/pharmacy-orders/" + order + "/review"), s.counter().pharmacist()))
				.andExpect(jsonPath("$.delivery").doesNotExist());
	}

	@Test
	void refusedPrescriptionLinesDoNotBlockTheRestOfTheOrder() throws Exception {
		Counter c = counter();
		Script script = script();
		String rx = listed(uniqueName(), false);
		String plain = listedFrom(entry(uniqueName(), false, false));
		stock(c.owner(), c.facility(), stockBody(rx, "RX-2", LATER, 5, 9000)).andExpect(status().isOk());
		stock(c.owner(), c.facility(), stockBody(plain, "PL-2", LATER, 5, 500)).andExpect(status().isOk());
		Shelf s = new Shelf(c, plain, "PL-2");
		String body = """
				{"facilityId":"%s","shareId":"%s","fulfilment":"PICKUP",
				 "lines":[{"medicineId":"%s","quantity":1},{"medicineId":"%s","quantity":1}]}"""
				.formatted(c.facility(), shared(script, c), rx, plain);
		String order = read(place(script.patient(), body, UUID.randomUUID().toString()).andExpect(status().isCreated()), "$.id");

		act(c.pharmacist(), order, "decision", "{\"lines\":[{\"line\":1,\"quantity\":0},{\"line\":2,\"quantity\":1}]}")
				.andExpect(status().isOk()).andExpect(jsonPath("$.totalTzs").value(500));
		String code = read(act(script.patient(), order, "confirmation", null).andExpect(status().isOk()), "$.handoverCode");

		handover(s, order, code).andExpect(status().isOk());
	}

	@Test
	void cancelledOrdersDoNotHideOpenOnesFromTheLimit() throws Exception {
		Shelf s = shelf(30);
		String patient = patient();
		for (int i = 0; i < 5; i++) {
			placed(patient, s, 1);
		}
		jdbc.update("""
				insert into pharmacy.orders (id, patient_user_id, patient_id, patient_public_id, facility_id, fulfilment, created_at)
				select gen_random_uuid(), patient_user_id, patient_id, patient_public_id, facility_id, 'PICKUP', now()
				from pharmacy.orders, generate_series(1, 60) where facility_id = ?::uuid and patient_user_id = ?
				  and id = (select id from pharmacy.orders where patient_user_id = ? limit 1)""",
				s.counter().facility(), userId(patient), userId(patient));
		jdbc.update("""
				insert into pharmacy.order_events (order_id, event, recorded_by, recorded_at)
				select o.id, 'CANCELLED', o.patient_user_id, now() from pharmacy.orders o
				where o.patient_user_id = ? and not exists (select 1 from pharmacy.order_lines l where l.order_id = o.id)""",
				userId(patient));

		place(patient, orderBody(s.counter().facility(), s.medicine(), 1), UUID.randomUUID().toString())
				.andExpect(status().isUnprocessableEntity());
	}

	@Test
	void theOrderIsChecked() throws Exception {
		Shelf s = shelf(30);
		String patient = patient();
		String line = "{\"medicineId\":\"" + s.medicine() + "\",\"quantity\":1}";
		String body = orderBody(s.counter().facility(), s.medicine(), 1);

		place(patient, body.replace(line, line + "," + line), UUID.randomUUID().toString())
				.andExpect(status().isUnprocessableEntity());
		place(patient, orderBody(s.counter().facility(), s.medicine(), 21), UUID.randomUUID().toString())
				.andExpect(status().isBadRequest());
		place(patient, body.replaceFirst("\\{", "{\"totalTzs\":1,"), UUID.randomUUID().toString())
				.andExpect(status().isBadRequest());
		place(patient, body.replaceFirst("\\{", "{\"shareId\":\"" + UUID.randomUUID() + "\","), UUID.randomUUID().toString())
				.andExpect(status().isUnprocessableEntity());
		place(patient, orderBody(UUID.randomUUID().toString(), s.medicine(), 1), UUID.randomUUID().toString())
				.andExpect(status().isNotFound());

		String order = placed(patient, s, 2);
		accept(s, order, 3).andExpect(status().isUnprocessableEntity());
		accept(s, order, 0).andExpect(status().isUnprocessableEntity());
		act(patient, order, "confirmation", null).andExpect(status().isUnprocessableEntity());
		act(s.counter().pharmacist(), order, "decision", "{\"rejectionReason\":\"BECAUSE\"}")
				.andExpect(status().isUnprocessableEntity());
		act(s.counter().pharmacist(), order, "decision", "{\"rejectionReason\":\"OUT_OF_STOCK\"}").andExpect(status().isOk())
				.andExpect(jsonPath("$.status").value("REJECTED")).andExpect(jsonPath("$.rejectionReason").value("OUT_OF_STOCK"));
	}
}
