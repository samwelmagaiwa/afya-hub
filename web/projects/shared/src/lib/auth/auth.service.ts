import { Injectable, computed, inject, signal } from '@angular/core';
import { OIDC_USER_MANAGER } from './auth-config';
import { safeReturnPath } from './safe-redirect';

/** A 401 this soon after sign-in means the account is refused, not that the session expired. */
const FRESH_SIGN_IN_MS = 60_000;

/**
 * Sign-in for a portal: Authorization Code with PKCE through Keycloak. The access token is kept in memory only.
 * After a reload there is no token, so the portal starts sign-in again; Keycloak's own session makes that one redirect.
 */
@Injectable({ providedIn: 'root' })
export class AuthService {
  private readonly manager = inject(OIDC_USER_MANAGER);
  private readonly token = signal<string | null>(null);
  private signedInAt = 0;

  readonly signedIn = computed(() => this.token() !== null);

  constructor() {
    this.manager.events.addUserLoaded((user) => this.token.set(user.access_token));
    this.manager.events.addUserUnloaded(() => this.token.set(null));
    this.manager.events.addAccessTokenExpired(() => this.token.set(null));
    this.manager.events.addSilentRenewError(() => this.token.set(null));
  }

  accessToken(): string | null {
    return this.token();
  }

  /** Starts sign-in and remembers the portal path to return to (checked again on the way back). */
  async signIn(returnPath: string): Promise<void> {
    await this.manager.signinRedirect({ state: safeReturnPath(returnPath) });
  }

  /** Finishes sign-in on the callback page and returns the path to open next. Throws if the response is not valid. */
  async completeSignIn(): Promise<string> {
    const user = await this.manager.signinRedirectCallback();
    this.token.set(user.access_token);
    this.signedInAt = Date.now();
    // Take the one-time code and state out of the address bar and history entry.
    window.history.replaceState({}, '', '/auth/callback');
    return safeReturnPath(user.state);
  }

  /** True just after sign-in, when a 401 should not trigger another sign-in (it would loop). */
  justSignedIn(): boolean {
    return Date.now() - this.signedInAt < FRESH_SIGN_IN_MS;
  }

  /** Forgets the in-memory session without going to Keycloak. */
  clearSession(): void {
    this.token.set(null);
    void this.manager.removeUser();
  }

  async signOut(): Promise<void> {
    this.token.set(null);
    await this.manager.signoutRedirect();
  }
}
