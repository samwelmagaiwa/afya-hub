import { TestBed } from '@angular/core/testing';
import { User } from 'oidc-client-ts';
import { AUTH_CONFIG, OIDC_USER_MANAGER, OidcManager, createUserManager } from './auth-config';
import { AuthService } from './auth.service';

const config = {
  issuer: 'http://localhost:8180/realms/afya',
  clientId: 'compliance-portal',
  apiBaseUrl: 'http://localhost:8080',
};

function fakeUser(state: unknown): User {
  return { access_token: 'access-token-value', state } as unknown as User;
}

function setup(manager: Partial<OidcManager>) {
  const full = {
    events: {
      addUserLoaded: () => undefined,
      addUserUnloaded: () => undefined,
      addAccessTokenExpired: () => undefined,
      addSilentRenewError: () => undefined,
    },
    removeUser: () => Promise.resolve(),
    ...manager,
  } as unknown as OidcManager;
  TestBed.configureTestingModule({
    providers: [
      { provide: AUTH_CONFIG, useValue: config },
      { provide: OIDC_USER_MANAGER, useValue: full },
    ],
  });
  return TestBed.inject(AuthService);
}

describe('AuthService', () => {
  it('starts signed out and returns to a safe path after sign-in', async () => {
    const auth = setup({ signinRedirectCallback: () => Promise.resolve(fakeUser('/audit')) });
    expect(auth.signedIn()).toBe(false);
    expect(await auth.completeSignIn()).toBe('/audit');
    expect(auth.signedIn()).toBe(true);
    expect(auth.accessToken()).toBe('access-token-value');
    expect(auth.justSignedIn()).toBe(true);
  });

  it('does not follow a return address that leaves the portal', async () => {
    const auth = setup({
      signinRedirectCallback: () => Promise.resolve(fakeUser('https://evil.example')),
    });
    expect(await auth.completeSignIn()).toBe('/');
  });

  it('gives no session when the response is invalid (state mismatch, bad code)', async () => {
    const auth = setup({
      signinRedirectCallback: () => Promise.reject(new Error('No matching state found')),
    });
    await expect(auth.completeSignIn()).rejects.toThrow();
    expect(auth.signedIn()).toBe(false);
    expect(auth.accessToken()).toBeNull();
  });

  it('removes the one-time code from the address bar', async () => {
    window.history.replaceState({}, '', '/auth/callback?code=abc&state=xyz');
    const auth = setup({ signinRedirectCallback: () => Promise.resolve(fakeUser('/')) });
    await auth.completeSignIn();
    expect(window.location.search).toBe('');
  });

  it('sends only a checked return path to Keycloak', async () => {
    let sent: unknown;
    const auth = setup({
      signinRedirect: (args) => {
        sent = args?.state;
        return Promise.resolve();
      },
    });
    await auth.signIn('//evil.example');
    expect(sent).toBe('/');
  });

  it('forgets the session on clearSession', async () => {
    const auth = setup({ signinRedirectCallback: () => Promise.resolve(fakeUser('/')) });
    await auth.completeSignIn();
    auth.clearSession();
    expect(auth.signedIn()).toBe(false);
  });
});

describe('real user manager settings', () => {
  it('uses the code flow with PKCE and no client secret', () => {
    const settings = createUserManager(config).settings;
    expect(settings.response_type).toBe('code');
    expect(settings.client_id).toBe('compliance-portal');
    expect(settings.client_secret).toBeUndefined();
    expect(settings.acr_values).toBe('2');
    expect(settings.redirect_uri).toBe(`${window.location.origin}/auth/callback`);
  });

  it('keeps tokens out of localStorage and sessionStorage', async () => {
    localStorage.clear();
    sessionStorage.clear();
    const manager = createUserManager(config);
    const user = new User({
      access_token: 'SECRET-ACCESS-TOKEN',
      refresh_token: 'SECRET-REFRESH-TOKEN',
      id_token: 'SECRET-ID-TOKEN',
      token_type: 'Bearer',
      profile: { sub: 'x', iss: 'i', aud: 'a', exp: 1, iat: 1 },
      expires_at: Math.floor(Date.now() / 1000) + 300,
    } as never);
    await manager.storeUser(user);
    const everything = JSON.stringify({ ...localStorage }) + JSON.stringify({ ...sessionStorage });
    expect(everything).not.toContain('SECRET-');
    expect((await manager.getUser())?.access_token).toBe('SECRET-ACCESS-TOKEN');
    expect(document.cookie).not.toContain('SECRET-');
  });
});
