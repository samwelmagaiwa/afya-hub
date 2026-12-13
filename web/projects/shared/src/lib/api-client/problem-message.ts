import { HttpErrorResponse } from '@angular/common/http';

/**
 * A short, plain message for a failed API call. The backend's error contract carries no internals, but the text shown
 * is chosen here from the status, never copied from the response, so nothing the server sends is displayed as is.
 */
export function problemMessage(error: unknown): string {
  const status = error instanceof HttpErrorResponse ? error.status : -1;
  switch (status) {
    case 0:
      return 'The service cannot be reached. Check your connection and try again.';
    case 400:
    case 422:
      return 'The request was not accepted. Check the values and try again.';
    case 401:
      return 'Your session has ended. Sign in again.';
    case 403:
      return 'You are not allowed to do this.';
    case 404:
      return 'That could not be found.';
    case 409:
      return 'That conflicts with the current state. Reload and try again.';
    case 429:
      return 'Too many requests. Wait a minute and try again.';
    case 503:
      return 'The service is temporarily unavailable. Try again shortly.';
    default:
      return 'Something went wrong. Try again, and contact support if it continues.';
  }
}
