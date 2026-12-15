package tz.healthcare.modules.payment.application.service;

import java.util.List;
import java.util.Locale;
import java.util.Optional;

import org.springframework.stereotype.Component;

import tz.healthcare.modules.payment.application.port.PaymentProvider;

/** The providers that are switched on. None is on by default, so payments are unavailable until one is configured. */
@Component
public class PaymentProviders {

	private final List<PaymentProvider> providers;

	PaymentProviders(List<PaymentProvider> providers) {
		this.providers = List.copyOf(providers);
	}

	/** By the code in the callback address ({@code sandbox}, case ignored); empty if no such provider is switched on. */
	public Optional<PaymentProvider> find(String code) {
		if (code == null) {
			return Optional.empty();
		}
		String wanted = code.toUpperCase(Locale.ROOT);
		return providers.stream().filter(p -> p.code().equals(wanted)).findFirst();
	}

	/** Every provider that is switched on. */
	public List<PaymentProvider> all() {
		return providers;
	}

	/** The provider new charges go to. */
	public Optional<PaymentProvider> primary() {
		return providers.stream().findFirst();
	}
}
