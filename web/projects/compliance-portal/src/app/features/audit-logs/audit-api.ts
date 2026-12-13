import { HttpClient, HttpParams } from '@angular/common/http';
import { Injectable, inject } from '@angular/core';
import { AUTH_CONFIG } from 'shared';

export interface AuditEvent {
  readonly seq: number;
  readonly id: string;
  readonly occurredAt: string;
  readonly actorUserId?: string | null;
  readonly action: string;
  readonly outcome: 'SUCCESS' | 'DENIED' | 'FAILURE';
  readonly resourceType?: string | null;
  readonly resourceId?: string | null;
  readonly correlationId?: string | null;
  readonly details: Readonly<Record<string, string>>;
  readonly hash: string;
}

export interface ChainVerification {
  readonly intact: boolean;
  readonly eventsChecked: number;
  readonly firstBrokenSeq?: number | null;
}

/** Matches the backend rule for the action filter, so a bad value is caught before a request is made. */
export const ACTION_PATTERN = /^[A-Z][A-Z0-9_]{2,63}$/;
export const PAGE_SIZE = 50;

@Injectable({ providedIn: 'root' })
export class AuditApi {
  private readonly http = inject(HttpClient);
  private readonly base = `${inject(AUTH_CONFIG).apiBaseUrl}/api/v1/audit`;

  events(options: { action?: string; before?: number }) {
    let params = new HttpParams().set('size', PAGE_SIZE);
    if (options.action) {
      params = params.set('action', options.action);
    }
    if (options.before !== undefined) {
      params = params.set('before', options.before);
    }
    return this.http.get<AuditEvent[]>(`${this.base}/events`, { params });
  }

  verifyChain() {
    return this.http.get<ChainVerification>(`${this.base}/chain-verification`);
  }
}
