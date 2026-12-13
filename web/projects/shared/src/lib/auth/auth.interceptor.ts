import { HttpErrorResponse, HttpInterceptorFn } from '@angular/common/http';
import { inject } from '@angular/core';
import { catchError, throwError } from 'rxjs';
import { AUTH_CONFIG } from './auth-config';
import { AuthService } from './auth.service';

function originOf(url: string): string | null {
  try {
    return new URL(url, window.location.origin).origin;
  } catch {
    return null;
  }
}

/**
 * Adds the bearer token to requests for the API origin and to nothing else, so a request to any other host can never
 * carry it. A 401 from the API ends the session and starts sign-in again, unless the user has only just signed in:
 * then the account itself is refused and signing in again would loop.
 */
export const authInterceptor: HttpInterceptorFn = (request, next) => {
  const auth = inject(AuthService);
  const config = inject(AUTH_CONFIG);
  const apiOrigin = originOf(config.apiBaseUrl || '/');

  // A URL that cannot be read, or that points anywhere but the API, goes out without the token.
  if (apiOrigin === null || originOf(request.url) !== apiOrigin) {
    return next(request);
  }
  const token = auth.accessToken();
  const outgoing = token
    ? request.clone({ setHeaders: { Authorization: `Bearer ${token}` } })
    : request;

  return next(outgoing).pipe(
    catchError((error: unknown) => {
      if (error instanceof HttpErrorResponse && error.status === 401 && !auth.justSignedIn()) {
        auth.clearSession();
        void auth.signIn(window.location.pathname + window.location.search);
      }
      return throwError(() => error);
    }),
  );
};
