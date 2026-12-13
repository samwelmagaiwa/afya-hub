import { TestBed } from '@angular/core/testing';
import {
  ActivatedRouteSnapshot,
  Router,
  RouterStateSnapshot,
  UrlTree,
  provideRouter,
} from '@angular/router';
import { AuthService } from './auth.service';
import { CurrentUserService, UserAccount } from './current-user.service';
import { roleGuard, signedInGuard } from './guards';

function run(
  guard: (r: ActivatedRouteSnapshot, s: RouterStateSnapshot) => unknown,
  url = '/audit',
) {
  return TestBed.runInInjectionContext(() =>
    guard({} as ActivatedRouteSnapshot, { url } as RouterStateSnapshot),
  );
}

describe('guards', () => {
  const signIns: string[] = [];
  let account: UserAccount | null;

  function setup(signedIn: boolean) {
    signIns.length = 0;
    TestBed.configureTestingModule({
      providers: [
        provideRouter([]),
        {
          provide: AuthService,
          useValue: {
            signedIn: () => signedIn,
            signIn: (p: string) => {
              signIns.push(p);
              return Promise.resolve();
            },
          },
        },
        {
          provide: CurrentUserService,
          useFactory: () => {
            const service = {
              user: () => account,
              load: () => Promise.resolve(account),
              hasAnyRole: (...roles: string[]) =>
                !!account &&
                account.status === 'ACTIVE' &&
                roles.some((r) => (account!.roles as string[]).includes(r)),
            };
            return service;
          },
        },
      ],
    });
  }

  it('sends a visitor without a session to sign-in and remembers where they were going', () => {
    setup(false);
    expect(run(signedInGuard, '/audit?action=X')).toBe(false);
    expect(signIns).toEqual(['/audit?action=X']);
  });

  it('lets a signed-in visitor through', () => {
    setup(true);
    expect(run(signedInGuard)).toBe(true);
    expect(signIns).toHaveLength(0);
  });

  it('opens a screen only for a listed role, as reported by the backend', async () => {
    setup(true);
    account = { id: 'u', status: 'ACTIVE', roles: ['COMPLIANCE_OFFICER'] };
    expect(await run(roleGuard('COMPLIANCE_OFFICER', 'DPO_SECURITY_OFFICER'))).toBe(true);
  });

  it.each([
    ['a different role', { id: 'u', status: 'ACTIVE', roles: ['SUPPORT_AGENT'] }],
    ['a suspended account', { id: 'u', status: 'SUSPENDED', roles: ['COMPLIANCE_OFFICER'] }],
    ['no account', null],
  ] as const)('sends %s to the no-access page', async (_name, value) => {
    setup(true);
    account = value as UserAccount | null;
    const result = await run(roleGuard('COMPLIANCE_OFFICER'));
    expect(result).toBeInstanceOf(UrlTree);
    expect(TestBed.inject(Router).serializeUrl(result as UrlTree)).toBe('/forbidden');
  });
});
