import { InjectionToken, Provider } from '@angular/core';
import { InMemoryWebStorage, UserManager, WebStorageStateStore } from 'oidc-client-ts';

/** Public values only. A portal never holds a secret: it is a public client that signs in with PKCE. */
export interface AuthConfig {
  /** Keycloak realm URL, for example `http://localhost:8180/realms/afya`. */
  readonly issuer: string;
  /** The portal's own Keycloak client id. */
  readonly clientId: string;
  /** Origin of the API. Empty means the page's own origin (behind the gateway). The token is sent only here. */
  readonly apiBaseUrl: string;
}

export const AUTH_CONFIG = new InjectionToken<AuthConfig>('AUTH_CONFIG');

/** The part of `UserManager` the library uses, so tests can replace it. */
export type OidcManager = Pick<
  UserManager,
  'signinRedirect' | 'signinRedirectCallback' | 'signoutRedirect' | 'removeUser' | 'events'
>;

export const OIDC_USER_MANAGER = new InjectionToken<OidcManager>('OIDC_USER_MANAGER');

/**
 * Builds the real manager. Tokens go to an in-memory store, never to localStorage, sessionStorage or cookies. Only
 * the single-use PKCE state and verifier use sessionStorage, for the length of the redirect.
 */
export function createUserManager(config: AuthConfig): UserManager {
  const origin = window.location.origin;
  return new UserManager({
    authority: config.issuer,
    client_id: config.clientId,
    redirect_uri: `${origin}/auth/callback`,
    post_logout_redirect_uri: `${origin}/`,
    response_type: 'code',
    scope: 'openid',
    // Ask for a second factor. The identity provider decides what that means; the API still checks the level in the
    // token it receives, so this request is a convenience and not the control (docs/security/MFA_THREAT_MODEL.md).
    acr_values: '2',
    loadUserInfo: false,
    filterProtocolClaims: true,
    automaticSilentRenew: true,
    userStore: new WebStorageStateStore({ store: new InMemoryWebStorage() }),
    stateStore: new WebStorageStateStore({ store: window.sessionStorage }),
  });
}

export function provideAuth(config: AuthConfig): Provider[] {
  return [
    { provide: AUTH_CONFIG, useValue: config },
    { provide: OIDC_USER_MANAGER, useFactory: () => createUserManager(config) },
  ];
}
