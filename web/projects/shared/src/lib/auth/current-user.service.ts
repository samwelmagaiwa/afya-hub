import { HttpClient } from '@angular/common/http';
import { Injectable, inject, signal } from '@angular/core';
import { firstValueFrom } from 'rxjs';
import { AUTH_CONFIG } from './auth-config';

export type Role =
  | 'SUPER_ADMIN'
  | 'PLATFORM_ADMIN'
  | 'VERIFICATION_OFFICER'
  | 'CLINICAL_REVIEWER'
  | 'SUPPORT_AGENT'
  | 'COMPLIANCE_OFFICER'
  | 'DPO_SECURITY_OFFICER';

export interface UserAccount {
  readonly id: string;
  readonly status: 'ACTIVE' | 'SUSPENDED';
  readonly roles: readonly Role[];
}

/**
 * The signed-in user's roles, read from the backend on every load. They are never taken from the token or kept in
 * local storage, so a stale or edited token cannot open a screen. Showing or hiding screens is a convenience; the
 * backend checks every call again.
 */
@Injectable({ providedIn: 'root' })
export class CurrentUserService {
  private readonly http = inject(HttpClient);
  private readonly config = inject(AUTH_CONFIG);
  readonly user = signal<UserAccount | null>(null);

  /** Loads the account, or null if the backend does not accept this user (not signed in, suspended, unknown). */
  async load(): Promise<UserAccount | null> {
    try {
      const account = await firstValueFrom(
        this.http.get<UserAccount>(`${this.config.apiBaseUrl}/api/v1/users/me`),
      );
      this.user.set(account);
      return account;
    } catch {
      this.user.set(null);
      return null;
    }
  }

  hasAnyRole(...roles: Role[]): boolean {
    const account = this.user();
    return (
      !!account && account.status === 'ACTIVE' && roles.some((role) => account.roles.includes(role))
    );
  }
}
