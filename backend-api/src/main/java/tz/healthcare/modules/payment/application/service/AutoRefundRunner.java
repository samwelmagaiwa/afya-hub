package tz.healthcare.modules.payment.application.service;

import java.util.List;

import org.slf4j.Logger;
import org.slf4j.LoggerFactory;
import org.springframework.stereotype.Service;

import tz.healthcare.modules.payment.domain.enums.RefundReason;
import tz.healthcare.modules.payment.domain.model.PaymentIntent;
import tz.healthcare.modules.payment.domain.repository.PaymentRepository;
import tz.healthcare.shared.ports.AppointmentPayments;

/**
 * Sends money back for payments whose appointment was cancelled or can no longer use them. It reads the flagged payments
 * and hands each to the refund service, which works in its own transaction: one failing payment never stops the others,
 * and this class holds no transaction itself so it can never wait on a lock the sweep holds.
 */
@Service
public class AutoRefundRunner {

	private static final Logger log = LoggerFactory.getLogger(AutoRefundRunner.class);
	private static final int BATCH = 50;

	private final PaymentRepository payments;
	private final AppointmentPayments appointments;
	private final RefundService refunds;
	private final PaymentProperties properties;

	AutoRefundRunner(PaymentRepository payments, AppointmentPayments appointments, RefundService refunds,
			PaymentProperties properties) {
		this.properties = properties;
		this.payments = payments;
		this.appointments = appointments;
		this.refunds = refunds;
	}

	/** The number of refunds started. */
	public int run() {
		int started = 0;
		List<PaymentIntent> flagged = payments.findFlagged(BATCH, properties.autoRefundMaxFailures());
		for (PaymentIntent intent : flagged) {
			String status = appointments.findPayable(intent.appointmentId()).map(AppointmentPayments.Payable::status).orElse("MISSING");
			RefundReason reason = "CANCELLED".equals(status) ? RefundReason.APPOINTMENT_CANCELLED : RefundReason.APPOINTMENT_NOT_PAYABLE;
			try {
				if (refunds.refundAutomatically(intent.id(), reason)) {
					started++;
				}
			}
			catch (RuntimeException ex) {
				// The provider may be down. The payment stays flagged and is tried again, up to the failure limit of
				// refunds that were sent and failed; nothing about the payer or the payment is logged.
				log.warn("Automatic refund could not be started: {}", ex.getClass().getSimpleName());
			}
		}
		return started;
	}
}
