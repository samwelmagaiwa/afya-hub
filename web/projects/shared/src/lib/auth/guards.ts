import { inject } from '@angular/core';
import { CanActivateFn, Router } from '@angular/router';
import { AuthService } from './auth.service';
import { CurrentUserService, Role } from './current-user.service';

/** Sends a visitor without a session to sign-in. A convenience: the backend rejects calls without a valid token. */
export const signedInGuard: CanActivateFn = (_route, state) => {
  const auth = inject(AuthService);
  if (auth.signedIn()) {
    return true;
  }
  void auth.signIn(state.url);
  return false;
};

/** Shows a screen only to the listed roles, as the backend reports them. A convenience, not the boundary. */
export function roleGuard(...roles: Role[]): CanActivateFn {
  return async () => {
    // Everything is injected before the first await: inject() only works while the guard is starting.
    const users = inject(CurrentUserService);
    const router = inject(Router);
    await users.load();
    return users.hasAnyRole(...roles) ? true : router.createUrlTree(['/forbidden']);
  };
}
