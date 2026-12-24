package tz.healthcare.modules.pharmacy.application.service;

import java.nio.charset.StandardCharsets;
import java.security.MessageDigest;
import java.security.SecureRandom;
import java.time.Clock;
import java.time.Instant;
import java.time.LocalDate;
import java.time.ZoneId;
import java.util.ArrayList;
import java.util.Comparator;
import java.util.HashSet;
import java.util.List;
import java.util.Map;
import java.util.Set;
import java.util.UUID;
import java.util.regex.Pattern;

import org.springframework.stereotype.Service;
import org.springframework.transaction.annotation.Transactional;

import tz.healthcare.modules.pharmacy.application.dto.MedicineDtos.MedicineView;
import tz.healthcare.modules.pharmacy.application.dto.OrderDtos.DeliveryView;
import tz.healthcare.modules.pharmacy.application.dto.OrderDtos.LineAnswer;
import tz.healthcare.modules.pharmacy.application.dto.OrderDtos.NewLine;
import tz.healthcare.modules.pharmacy.application.dto.OrderDtos.NewOrder;
import tz.healthcare.modules.pharmacy.application.dto.OrderDtos.OrderLineView;
import tz.healthcare.modules.pharmacy.application.dto.OrderDtos.OrderList;
import tz.healthcare.modules.pharmacy.application.dto.OrderDtos.OrderView;
import tz.healthcare.modules.pharmacy.domain.enums.OrderRejection;
import tz.healthcare.modules.pharmacy.domain.enums.OrderStatus;
import tz.healthcare.modules.pharmacy.domain.model.Medicine;
import tz.healthcare.modules.pharmacy.domain.model.Order;
import tz.healthcare.modules.pharmacy.domain.model.PrescriptionShare;
import tz.healthcare.modules.pharmacy.domain.repository.MedicineRepository;
import tz.healthcare.modules.pharmacy.domain.repository.OrderRepository;
import tz.healthcare.modules.pharmacy.domain.repository.PharmacyRepository;
import tz.healthcare.shared.audit.AuditEntry;
import tz.healthcare.shared.audit.AuditOutcome;
import tz.healthcare.shared.audit.AuditRecorder;
import tz.healthcare.shared.crypto.FieldCipher;
import tz.healthcare.shared.error.DomainExceptions.Conflict;
import tz.healthcare.shared.error.DomainExceptions.NotFound;
import tz.healthcare.shared.error.DomainExceptions.RuleViolation;
import tz.healthcare.shared.idempotency.IdempotencyKey;
import tz.healthcare.shared.model.ServiceFamily;
import tz.healthcare.shared.model.ServiceMode;
import tz.healthcare.shared.ports.FacilityDirectory;
import tz.healthcare.shared.ports.FacilityDirectory.VerifiedFacility;
import tz.healthcare.shared.ports.PatientDirectory;
import tz.healthcare.shared.ports.PatientDirectory.PatientRef;
import tz.healthcare.shared.ports.PrescriptionDirectory;
import tz.healthcare.shared.security.Actor;
import tz.healthcare.shared.security.CurrentActor;
import tz.healthcare.shared.validation.PlainText;
import tools.jackson.databind.json.JsonMapper;

/**
 * Orders from one patient to one pharmacy: placed, answered by a pharmacist, confirmed (which holds stock), made ready and
 * handed over against a code. No money moves through the platform. Threat model: docs/security/PHASE6C_THREAT_MODEL.md.
 */
@Service
public class OrderService {

	private static final JsonMapper JSON = JsonMapper.builder().build();
	private static final ZoneId ZONE = ZoneId.of("Africa/Dar_es_Salaam");
	private static final Pattern PHONE = Pattern.compile("^\\+?[0-9]{9,15}$");
	private static final SecureRandom RANDOM = new SecureRandom();
	private static final int MAX_LINES = 10;
	private static final int MAX_PACKS = 20;
	private static final int MAX_OPEN = 5;
	private static final int MAX_CODE_TRIES = 5;

	private final OrderRepository orders;
	private final MedicineRepository medicines;
	private final PharmacyRepository shares;
	private final PharmacyService pharmacy;
	private final PrescriptionDirectory prescriptions;
	private final FacilityDirectory facilities;
	private final PatientDirectory patients;
	private final AuditRecorder audit;
	private final FieldCipher cipher;
	private final Clock clock = Clock.systemUTC();

	OrderService(OrderRepository orders, MedicineRepository medicines, PharmacyRepository shares, PharmacyService pharmacy,
			PrescriptionDirectory prescriptions, FacilityDirectory facilities, PatientDirectory patients, AuditRecorder audit,
			FieldCipher cipher) {
		this.orders = orders;
		this.medicines = medicines;
		this.shares = shares;
		this.pharmacy = pharmacy;
		this.prescriptions = prescriptions;
		this.facilities = facilities;
		this.patients = patients;
		this.audit = audit;
		this.cipher = cipher;
	}

	// ---- the patient ----

	@Transactional("pharmacyTx")
	public OrderView place(NewOrder c, String idempotencyKey) {
		Actor actor = CurrentActor.require();
		PatientRef patient = patient(actor);
		String key = IdempotencyKey.validate(idempotencyKey);
		if (key == null) {
			throw new RuleViolation("An Idempotency-Key header is required.");
		}
		String requestHash = cipher.blindIndex("pharmacy.order|" + JSON.writeValueAsString(c));
		orders.lock("patient|" + actor.userId());
		Instant now = clock.instant();
		var prior = shares.findIdempotent(actor.userId(), key);
		if (prior.isPresent()) {
			IdempotencyKey.requireSameRequest(prior.get(), requestHash);
			return view(own(actor, prior.get().resourceId()), now, true);
		}
		VerifiedFacility facility = pharmacy(c.facilityId()).orElseThrow(() -> new NotFound("Pharmacy not found."));
		if (c.lines() == null || c.lines().isEmpty() || c.lines().size() > MAX_LINES) {
			throw new RuleViolation("An order has 1 to " + MAX_LINES + " lines.");
		}
		boolean needsPrescription = false;
		List<Order.Item> items = new ArrayList<>();
		Set<UUID> seen = new HashSet<>();
		for (NewLine l : c.lines()) {
			Medicine m = medicines.find(l.medicineId()).filter(Medicine::listable)
					.orElseThrow(() -> new RuleViolation("A medicine here cannot be ordered."));
			if (!seen.add(m.id())) {
				throw new RuleViolation("A medicine appears twice.");
			}
			if (l.quantity() < 1 || l.quantity() > MAX_PACKS) {
				throw new RuleViolation("A line is for 1 to " + MAX_PACKS + " packs.");
			}
			needsPrescription |= m.prescriptionRequired();
			items.add(new Order.Item(items.size() + 1, m.id(), l.quantity(), null, null));
		}
		if (needsPrescription && c.shareId() == null) {
			throw new RuleViolation("This order needs a prescription sent to this pharmacy.");
		}
		if (!needsPrescription && c.shareId() != null) {
			throw new RuleViolation("This order does not need a prescription.");
		}
		if (c.shareId() != null) {
			PrescriptionShare share = shares.findShare(c.shareId())
					.filter(s -> s.sharedByUser().equals(actor.userId()) && s.facilityId().equals(c.facilityId()))
					.orElseThrow(() -> new RuleViolation("That prescription was not sent to this pharmacy by you."));
			if (share.outcome() != null || !now.isBefore(share.expiresAt())
					|| !prescriptions.find(share.prescriptionId()).filter(p -> p.active()).isPresent()) {
				throw new RuleViolation("That prescription is no longer open at this pharmacy.");
			}
		}
		UUID id = UUID.randomUUID();
		String deliveryEnc = null;
		if (c.delivery()) {
			if (!facility.services().get(ServiceFamily.PHARMACY).contains(ServiceMode.HOME_VISIT)) {
				throw new RuleViolation("This pharmacy does not deliver.");
			}
			String address = c.address() == null ? "" : PlainText.check(c.address().strip());
			if (address.length() < 10 || address.length() > 200) {
				throw new RuleViolation("A delivery needs an address of 10 to 200 characters.");
			}
			if (c.phone() == null || !PHONE.matcher(c.phone()).matches()) {
				throw new RuleViolation("A delivery needs a phone number.");
			}
			deliveryEnc = cipher.encrypt(JSON.writeValueAsString(new DeliveryView(address, c.phone())), context("delivery", id));
		}
		List<Order> open = orders.unfinishedOfPatient(actor.userId(), oldestOpen(now)).stream()
				.filter(o -> o.status(now).open()).toList();
		// One dispensing must never be able to release two orders.
		if (c.shareId() != null && open.stream().anyMatch(o -> c.shareId().equals(o.shareId()))) {
			throw new RuleViolation("There is already an open order for that prescription.");
		}
		if (open.size() >= MAX_OPEN) {
			throw new RuleViolation("Finish or cancel an open order before placing another.");
		}
		Order order = new Order(id, actor.userId(), patient.patientId(), patient.publicId(), c.facilityId(), c.shareId(),
				c.delivery(), deliveryEnc, now, items, Map.of());
		orders.insert(order);
		shares.storeIdempotent(actor.userId(), key, requestHash, id, now);
		record("PHARMACY_ORDER_PLACED", actor, order);
		return view(order, now, true);
	}

	@Transactional(value = "pharmacyTx", readOnly = true)
	public OrderList mine() {
		Actor actor = CurrentActor.require();
		patient(actor);
		Instant now = clock.instant();
		return new OrderList(orders.ofPatient(actor.userId(), 50).stream().map(o -> view(o, now, true)).toList());
	}

	@Transactional(value = "pharmacyTx", readOnly = true)
	public OrderView get(UUID id) {
		Actor actor = CurrentActor.require();
		patient(actor);
		return view(own(actor, id), clock.instant(), true);
	}

	/** Agrees to the price and holds the stock, earliest expiry first. */
	@Transactional("pharmacyTx")
	public OrderView confirm(UUID id) {
		Actor actor = CurrentActor.require();
		patient(actor);
		orders.lock(id.toString());
		Order order = own(actor, id);
		Instant now = clock.instant();
		require(order, now, OrderStatus.ACCEPTED);
		LocalDate today = LocalDate.now(ZONE);
		// Shelves are locked in one order everywhere, so two confirmations cannot wait on each other.
		for (Order.Item item : order.items().stream().sorted(Comparator.comparing(Order.Item::medicineId)).toList()) {
			int wanted = item.acceptedQuantity();
			if (wanted == 0) {
				continue;
			}
			if (medicines.find(item.medicineId()).filter(Medicine::listable).isEmpty()) {
				throw new RuleViolation("A medicine here can no longer be supplied. Cancel and order again.");
			}
			orders.lock("shelf|" + order.facilityId() + "|" + item.medicineId());
			for (var batch : orders.freeBatches(order.facilityId(), item.medicineId(), today,
					now.minus(MedicineService.OFFER_LIMIT), now)) {
				int take = Math.min(wanted, batch.free());
				orders.reserve(id, order.facilityId(), item.medicineId(), batch.batchNumber(), take, now.plus(Order.HELD_FOR));
				wanted -= take;
				if (wanted == 0) {
					break;
				}
			}
			if (wanted > 0) {
				throw new RuleViolation("The pharmacy no longer has enough. Cancel and order again.");
			}
		}
		event(order, "CONFIRMED", actor, now, null);
		orders.insertCode(id, cipher.encrypt("%06d".formatted(RANDOM.nextInt(1_000_000)), context("code", id)));
		record("PHARMACY_ORDER_CONFIRMED", actor, order);
		return view(own(actor, id), now, true);
	}

	@Transactional("pharmacyTx")
	public OrderView cancel(UUID id) {
		Actor actor = CurrentActor.require();
		patient(actor);
		orders.lock(id.toString());
		Order order = own(actor, id);
		Instant now = clock.instant();
		if (!order.status(now).open()) {
			throw new RuleViolation("This order is already over.");
		}
		event(order, "CANCELLED", actor, now, null);
		record("PHARMACY_ORDER_CANCELLED", actor, order);
		return view(own(actor, id), now, true);
	}

	// ---- the pharmacist ----

	@Transactional(value = "pharmacyTx", readOnly = true)
	public OrderList queue(UUID facilityId) {
		Actor actor = CurrentActor.require();
		if (!pharmacy.isPharmacistAt(actor, facilityId)) {
			throw new NotFound("Pharmacy not found.");
		}
		Instant now = clock.instant();
		List<OrderView> items = orders.unfinishedOfFacility(facilityId, oldestOpen(now), 100).stream()
				.filter(o -> o.status(now).open()).map(o -> view(o, now, false)).toList();
		audit.record(AuditEntry.of("PHARMACY_ORDERS_READ", AuditOutcome.SUCCESS, actor.userId(), "facility",
				facilityId.toString(), Map.of("count", String.valueOf(items.size()))));
		return new OrderList(items);
	}

	@Transactional(value = "pharmacyTx", readOnly = true)
	public OrderView review(UUID id) {
		Actor actor = CurrentActor.require();
		Order order = atMyPharmacy(actor, id);
		record("PHARMACY_ORDER_READ", actor, order);
		return view(order, clock.instant(), false);
	}

	/** Accepts in full or in part (no substitution), or rejects with a reason. The price is fixed here. */
	@Transactional("pharmacyTx")
	public OrderView decide(UUID id, List<LineAnswer> answers, String rejection) {
		Actor actor = CurrentActor.require();
		atMyPharmacy(actor, id);
		orders.lock(id.toString());
		Order order = atMyPharmacy(actor, id);
		Instant now = clock.instant();
		require(order, now, OrderStatus.SUBMITTED);
		if (rejection != null) {
			if (answers != null && !answers.isEmpty()) {
				throw new RuleViolation("Accept lines or reject the order, not both.");
			}
			OrderRejection reason;
			try {
				reason = OrderRejection.valueOf(rejection);
			}
			catch (IllegalArgumentException e) {
				throw new RuleViolation("The reason is not one of the known values.");
			}
			event(order, "REJECTED", actor, now, reason.name());
			record("PHARMACY_ORDER_REJECTED", actor, order);
			return view(atMyPharmacy(actor, id), now, false);
		}
		if (answers == null || answers.size() != order.items().size()
				|| answers.stream().map(LineAnswer::line).distinct().count() != answers.size()) {
			throw new RuleViolation("Answer every line once.");
		}
		if (answers.stream().allMatch(a -> a.quantity() == 0)) {
			throw new RuleViolation("To supply nothing, reject the order.");
		}
		LocalDate today = LocalDate.now(ZONE);
		for (LineAnswer a : answers) {
			Order.Item item = order.items().stream().filter(i -> i.line() == a.line()).findFirst()
					.orElseThrow(() -> new RuleViolation("A line is not on the order."));
			if (a.quantity() < 0 || a.quantity() > item.quantity()) {
				throw new RuleViolation("A quantity is more than what was asked for.");
			}
			int price = 0;
			if (a.quantity() > 0) {
				var batches = orders.freeBatches(order.facilityId(), item.medicineId(), today,
						now.minus(MedicineService.OFFER_LIMIT), now);
				if (batches.stream().mapToLong(OrderRepository.Batch::free).sum() < a.quantity()) {
					throw new RuleViolation("The stock figures do not cover this. Update your stock first.");
				}
				price = batches.stream().mapToInt(OrderRepository.Batch::unitPriceTzs).min().orElseThrow();
			}
			orders.insertQuote(id, a.line(), a.quantity(), price);
		}
		event(order, "ACCEPTED", actor, now, null);
		record("PHARMACY_ORDER_ACCEPTED", actor, order);
		return view(atMyPharmacy(actor, id), now, false);
	}

	@Transactional("pharmacyTx")
	public OrderView ready(UUID id) {
		Actor actor = CurrentActor.require();
		atMyPharmacy(actor, id);
		orders.lock(id.toString());
		Order order = atMyPharmacy(actor, id);
		Instant now = clock.instant();
		require(order, now, OrderStatus.CONFIRMED);
		event(order, "READY", actor, now, null);
		record("PHARMACY_ORDER_READY", actor, order);
		return view(atMyPharmacy(actor, id), now, false);
	}

	/**
	 * Hands the medicine over against the patient's code. A wrong code is counted and the count is kept although the request
	 * fails, so nothing else may be written before the code is checked.
	 */
	@Transactional(value = "pharmacyTx", noRollbackFor = WrongCode.class)
	public OrderView handover(UUID id, String code) {
		Actor actor = CurrentActor.require();
		atMyPharmacy(actor, id);
		orders.lock(id.toString());
		Order order = atMyPharmacy(actor, id);
		Instant now = clock.instant();
		OrderStatus status = order.status(now);
		if (status != OrderStatus.CONFIRMED && status != OrderStatus.READY) {
			throw new RuleViolation("This order is not waiting to be handed over.");
		}
		if (orders.codeFailures(id) >= MAX_CODE_TRIES) {
			throw new RuleViolation("Too many wrong codes. The patient must cancel and order again.");
		}
		String expected = orders.code(id).map(enc -> cipher.decrypt(enc, context("code", id)))
				.orElseThrow(() -> new Conflict("The order changed. Reload and try again."));
		if (code == null || !MessageDigest.isEqual(expected.getBytes(StandardCharsets.UTF_8),
				code.getBytes(StandardCharsets.UTF_8))) {
			orders.insertCodeFailure(id, actor.userId(), now);
			record("PHARMACY_HANDOVER_CODE_REFUSED", actor, order);
			throw new WrongCode();
		}
		if (orders.heldStockUnusable(id, LocalDate.now(ZONE))) {
			throw new RuleViolation("Stock held for this order is recalled, withdrawn or expired. Do not hand it over.");
		}
		boolean prescriptionLineGiven = order.items().stream().anyMatch(i -> i.acceptedQuantity() > 0
				&& medicines.find(i.medicineId()).filter(Medicine::prescriptionRequired).isPresent());
		if (prescriptionLineGiven) {
			var share = shares.findShare(order.shareId())
					.orElseThrow(() -> new Conflict("The order changed. Reload and try again."));
			boolean dispensed = shares.dispensingsOfPrescription(share.prescriptionId()).stream()
					.anyMatch(d -> d.shareId().equals(share.id()) && !d.dispensedAt().isBefore(order.createdAt()));
			if (!dispensed) {
				throw new RuleViolation("Record the dispensing against the prescription first.");
			}
		}
		for (var held : orders.held(id)) {
			orders.deduct(order.facilityId(), held.medicineId(), held.batchNumber(), held.quantity(), actor.userId(), now);
		}
		event(order, "COMPLETED", actor, now, null);
		record("PHARMACY_ORDER_COMPLETED", actor, order);
		return view(atMyPharmacy(actor, id), now, false);
	}

	/** Thrown after the failed try is written, so that the write survives. */
	static final class WrongCode extends RuleViolation {

		WrongCode() {
			super("That code is not right.");
		}
	}

	// ---- rules ----

	/** No order created before this can still be open: two answering periods and one holding period. */
	private static Instant oldestOpen(Instant now) {
		return now.minus(Order.ANSWER_WITHIN.multipliedBy(2)).minus(Order.HELD_FOR);
	}

	private PatientRef patient(Actor actor) {
		return patients.findByUser(actor.userId())
				.orElseThrow(() -> new NotFound("Set up your patient profile first."));
	}

	private Order own(Actor actor, UUID id) {
		return orders.find(id).filter(o -> o.patientUserId().equals(actor.userId())).orElseThrow(OrderService::notFound);
	}

	/** A verified pharmacist approved at the order's pharmacy, who did not place it. */
	private Order atMyPharmacy(Actor actor, UUID id) {
		Order order = orders.find(id).filter(o -> pharmacy.isPharmacistAt(actor, o.facilityId()))
				.orElseThrow(OrderService::notFound);
		if (order.patientUserId().equals(actor.userId())) {
			throw new RuleViolation("A pharmacist cannot handle their own order.");
		}
		return order;
	}

	private java.util.Optional<VerifiedFacility> pharmacy(UUID facilityId) {
		return facilities.verifiedFacility(facilityId).filter(f -> f.services().containsKey(ServiceFamily.PHARMACY));
	}

	private static NotFound notFound() {
		return new NotFound("Order not found.");
	}

	private static void require(Order order, Instant now, OrderStatus wanted) {
		if (order.status(now) != wanted) {
			throw new RuleViolation("This cannot be done to the order as it stands.");
		}
	}

	private void event(Order order, String event, Actor actor, Instant now, String reason) {
		if (!orders.recordEvent(order.id(), event, actor.userId(), now, reason)) {
			throw new Conflict("The order changed. Reload and try again.");
		}
	}

	private static String context(String what, UUID id) {
		return "pharmacy.order." + what + "|" + id;
	}

	private void record(String action, Actor actor, Order order) {
		audit.record(AuditEntry.of(action, AuditOutcome.SUCCESS, actor.userId(), "pharmacyOrder", order.id().toString(),
				Map.of("facility", order.facilityId().toString())));
	}

	private OrderView view(Order o, Instant now, boolean forPatient) {
		OrderStatus status = o.status(now);
		List<OrderLineView> lines = o.items().stream().map(i -> {
			Medicine m = medicines.find(i.medicineId()).orElseThrow(OrderService::notFound);
			return new OrderLineView(i.line(),
					new MedicineView(m.id(), m.ingredient(), m.brand(), m.strength(), m.dosageForm().name(), m.packSize(),
							m.packUnit(), m.prescriptionRequired()),
					i.quantity(), i.acceptedQuantity(), i.unitPriceTzs());
		}).toList();
		Long total = o.events().containsKey("ACCEPTED")
				? o.items().stream().mapToLong(i -> (long) i.acceptedQuantity() * i.unitPriceTzs()).sum()
				: null;
		String code = null;
		if (forPatient && (status == OrderStatus.CONFIRMED || status == OrderStatus.READY)) {
			code = orders.code(o.id()).map(enc -> cipher.decrypt(enc, context("code", o.id()))).orElse(null);
		}
		DeliveryView delivery = o.delivery() && status.open()
				? JSON.readValue(cipher.decrypt(o.deliveryEnc(), context("delivery", o.id())), DeliveryView.class)
				: null;
		var rejected = o.events().get("REJECTED");
		return new OrderView(o.id(), status.name(), o.facilityId(),
				facilities.verifiedFacility(o.facilityId()).map(VerifiedFacility::name).orElse(null), o.patientPublicId(),
				o.shareId(), o.delivery() ? "DELIVERY" : "PICKUP", o.createdAt(), status.open() ? o.due() : null, lines, total,
				rejected == null ? null : rejected.reason(), code, delivery);
	}
}
