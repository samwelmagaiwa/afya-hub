package tz.healthcare.shared.security;

import org.springframework.security.core.Authentication;
import org.springframework.security.core.context.SecurityContextHolder;

/** Reads the caller from the security context. There is no way to get an actor from request data. */
public final class CurrentActor {

	private CurrentActor() {
	}

	/**
	 * @throws IllegalStateException if called outside an authenticated request (a programming error, never a
	 *         client error: endpoints are protected before they run)
	 */
	public static Actor require() {
		Authentication authentication = SecurityContextHolder.getContext().getAuthentication();
		if (authentication instanceof ActorAuthenticationToken token) {
			return token.actor();
		}
		throw new IllegalStateException("No authenticated actor");
	}
}
