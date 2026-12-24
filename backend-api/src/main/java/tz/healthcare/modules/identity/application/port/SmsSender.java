package tz.healthcare.modules.identity.application.port;

/**
 * Outbound port for sending one text message. The message holds a one-time code, so an adapter never logs the body and
 * never keeps it unless it is the development sandbox. An adapter that cannot send throws
 * {@link tz.healthcare.shared.error.DomainExceptions.Unavailable}.
 */
public interface SmsSender {

	/** @param phone the number in {@code +255XXXXXXXXX} form */
	void send(String phone, String message);
}
