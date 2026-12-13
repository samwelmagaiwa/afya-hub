import { HttpErrorResponse } from '@angular/common/http';
import { TestBed } from '@angular/core/testing';
import { of, throwError } from 'rxjs';
import { AuditApi, AuditEvent, PAGE_SIZE } from './audit-api';
import { AuditPage } from './audit-page';

function event(seq: number, overrides: Partial<AuditEvent> = {}): AuditEvent {
  return {
    seq,
    id: `id-${seq}`,
    occurredAt: '2026-12-01T10:00:00Z',
    actorUserId: null,
    action: 'ROLE_GRANTED',
    outcome: 'SUCCESS',
    details: {},
    hash: 'h',
    ...overrides,
  };
}

describe('AuditPage', () => {
  const calls: { action?: string; before?: number }[] = [];
  let pages: AuditEvent[][];
  let apiError: HttpErrorResponse | null;
  let chain: unknown;

  function render() {
    TestBed.configureTestingModule({
      imports: [AuditPage],
      providers: [
        {
          provide: AuditApi,
          useValue: {
            events: (options: { action?: string; before?: number }) => {
              calls.push(options);
              return apiError ? throwError(() => apiError) : of(pages.shift() ?? []);
            },
            verifyChain: () => of(chain),
          },
        },
      ],
    });
    const fixture = TestBed.createComponent(AuditPage);
    return fixture;
  }

  beforeEach(() => {
    calls.length = 0;
    pages = [];
    apiError = null;
    chain = { intact: true, eventsChecked: 7 };
  });

  it('shows markup in an API value as plain text, never as HTML', async () => {
    pages = [
      [
        event(1, {
          action: 'X_Y_Z',
          details: { note: '<img src=x onerror=alert(1)>' },
          resourceId: '<script>alert(1)</script>',
        }),
      ],
    ];
    const fixture = render();
    await fixture.whenStable();
    const el = fixture.nativeElement as HTMLElement;
    expect(el.querySelector('img')).toBeNull();
    expect(el.querySelector('script')).toBeNull();
    expect(el.textContent).toContain('<img src=x onerror=alert(1)>');
    expect(el.textContent).toContain('<script>alert(1)</script>');
  });

  it('pages with the sequence number of the last event shown', async () => {
    const full = Array.from({ length: PAGE_SIZE }, (_, i) => event(1000 - i));
    pages = [full, [event(5)]];
    const fixture = render();
    await fixture.whenStable();
    const more = Array.from((fixture.nativeElement as HTMLElement).querySelectorAll('button')).find(
      (b) => b.textContent?.includes('older'),
    );
    expect(more).toBeTruthy();
    more!.click();
    await fixture.whenStable();
    expect(calls[1]).toEqual({ action: undefined, before: 1000 - (PAGE_SIZE - 1) });
    expect((fixture.nativeElement as HTMLElement).querySelectorAll('tbody tr').length).toBe(
      PAGE_SIZE + 1,
    );
  });

  it('does not send an invalid action filter', async () => {
    const fixture = render();
    await fixture.whenStable();
    const page = fixture.componentInstance as unknown as { action: string; apply: () => void };
    page.action = "x'; drop table audit;--";
    page.apply();
    await fixture.whenStable();
    expect(calls).toHaveLength(1); // only the initial load
    expect((fixture.nativeElement as HTMLElement).textContent).toContain('capital letters');
  });

  it('sends a valid filter, upper-cased', async () => {
    const fixture = render();
    await fixture.whenStable();
    const page = fixture.componentInstance as unknown as { action: string; apply: () => void };
    page.action = ' access_denied ';
    page.apply();
    await fixture.whenStable();
    expect(calls[1].action).toBe('ACCESS_DENIED');
  });

  it('shows a plain message, not the server text, when the call fails', async () => {
    apiError = new HttpErrorResponse({
      status: 403,
      error: { title: 'internal detail tz.healthcare.Secret' },
    });
    const fixture = render();
    await fixture.whenStable();
    const text = (fixture.nativeElement as HTMLElement).textContent ?? '';
    expect(text).toContain('not allowed');
    expect(text).not.toContain('Secret');
  });

  it('reports a broken chain clearly', async () => {
    chain = { intact: false, eventsChecked: 12, firstBrokenSeq: 9 };
    const fixture = render();
    await fixture.whenStable();
    const verify = Array.from(
      (fixture.nativeElement as HTMLElement).querySelectorAll('button'),
    ).find((b) => b.textContent?.includes('Verify'));
    verify!.click();
    await fixture.whenStable();
    expect((fixture.nativeElement as HTMLElement).textContent).toContain('broken at event 9');
  });
});
