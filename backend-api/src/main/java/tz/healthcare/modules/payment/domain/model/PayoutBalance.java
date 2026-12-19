package tz.healthcare.modules.payment.domain.model;

/**
 * What a professional has earned, in whole shillings. {@code seasoned} is earned money whose visit was completed long enough
 * ago, with no dispute open. {@code committed} is what payouts already took (open or done). {@code available} is what can
 * be asked for now, never below zero; {@code shortfall} is how far refunds after a payout pushed the balance below zero.
 */
public record PayoutBalance(long seasoned, long inHold, long notCompleted, long disputed, long committed) {

	public long available() {
		return Math.max(0, seasoned - committed);
	}

	public long shortfall() {
		return Math.max(0, committed - seasoned);
	}
}
