import { HttpClient, provideHttpClient, withInterceptors } from '@angular/common/http';
import { HttpTestingController, provideHttpClientTesting } from '@angular/common/http/testing';
import { TestBed } from '@angular/core/testing';
import { AUTH_CONFIG } from './auth-config';
import { AuthService } from './auth.service';
import { authInterceptor } from './auth.interceptor';

describe('authInterceptor', () => {
  let http: HttpClient;
  let controller: HttpTestingController;
  let auth: {
    accessToken: () => string | null;
    justSignedIn: () => boolean;
    clearSession: () => void;
    signIn: (p: string) => Promise<void>;
  };
  let signIns: string[];
  let cleared: number;

  beforeEach(() => {
    signIns = [];
    cleared = 0;
    auth = {
      accessToken: () => 'the-token',
      justSignedIn: () => false,
      clearSession: () => cleared++,
      signIn: (path) => {
        signIns.push(path);
        return Promise.resolve();
      },
    };
    TestBed.configureTestingModule({
      providers: [
        {
          provide: AUTH_CONFIG,
          useValue: { issuer: 'x', clientId: 'x', apiBaseUrl: 'http://localhost:8080' },
        },
        { provide: AuthService, useValue: auth },
        provideHttpClient(withInterceptors([authInterceptor])),
        provideHttpClientTesting(),
      ],
    });
    http = TestBed.inject(HttpClient);
    controller = TestBed.inject(HttpTestingController);
  });

  afterEach(() => controller.verify());

  it('adds the token to requests for the API', () => {
    http.get('http://localhost:8080/api/v1/users/me').subscribe();
    const req = controller.expectOne('http://localhost:8080/api/v1/users/me');
    expect(req.request.headers.get('Authorization')).toBe('Bearer the-token');
    req.flush({});
  });

  it.each([
    'https://evil.example/collect',
    'http://localhost:8081/api/v1/users/me',
    'http://localhost:8080.evil.example/api', // not a valid URL at all
    'http://evil.example@localhost:9999/api',
    '/assets/config.json',
  ])('does not add the token to %s', (url) => {
    http.get(url).subscribe();
    const req = controller.expectOne(url);
    expect(req.request.headers.has('Authorization')).toBe(false);
    req.flush({});
  });

  it('ends the session and signs in again on a 401 from the API', () => {
    http.get('http://localhost:8080/api/v1/audit/events').subscribe({ error: () => undefined });
    controller
      .expectOne('http://localhost:8080/api/v1/audit/events')
      .flush({}, { status: 401, statusText: 'Unauthorized' });
    expect(cleared).toBe(1);
    expect(signIns).toHaveLength(1);
  });

  it('does not sign in again after a 401 right after sign-in (refused account)', () => {
    auth.justSignedIn = () => true;
    let failed = false;
    http.get('http://localhost:8080/api/v1/users/me').subscribe({ error: () => (failed = true) });
    controller
      .expectOne('http://localhost:8080/api/v1/users/me')
      .flush({}, { status: 401, statusText: 'Unauthorized' });
    expect(failed).toBe(true);
    expect(signIns).toHaveLength(0);
    expect(cleared).toBe(0);
  });

  it('shows a 403 without retrying or signing in', () => {
    http.get('http://localhost:8080/api/v1/audit/events').subscribe({ error: () => undefined });
    controller
      .expectOne('http://localhost:8080/api/v1/audit/events')
      .flush({}, { status: 403, statusText: 'Forbidden' });
    expect(signIns).toHaveLength(0);
  });

  it('ignores a 401 from another host', () => {
    http.get('https://other.example/x').subscribe({ error: () => undefined });
    controller
      .expectOne('https://other.example/x')
      .flush({}, { status: 401, statusText: 'Unauthorized' });
    expect(signIns).toHaveLength(0);
  });
});
