import { DatePipe } from '@angular/common';
import {
  ChangeDetectionStrategy,
  Component,
  OnInit,
  computed,
  inject,
  signal,
} from '@angular/core';
import { FormsModule } from '@angular/forms';
import { firstValueFrom } from 'rxjs';
import { problemMessage } from 'shared';
import { ACTION_PATTERN, AuditApi, AuditEvent, ChainVerification, PAGE_SIZE } from './audit-api';

/**
 * The audit trail, newest first. Every value from the API is shown as text (Angular interpolation); nothing is
 * rendered as HTML. Which events a user may read is decided by the backend, not by this page.
 */
@Component({
  selector: 'compliance-audit-page',
  imports: [DatePipe, FormsModule],
  changeDetection: ChangeDetectionStrategy.OnPush,
  styleUrl: './audit-page.scss',
  templateUrl: './audit-page.html',
})
export class AuditPage implements OnInit {
  private readonly api = inject(AuditApi);

  protected readonly events = signal<AuditEvent[]>([]);
  protected readonly loading = signal(false);
  protected readonly error = signal<string | null>(null);
  protected readonly hasMore = signal(false);
  protected readonly chain = signal<ChainVerification | null>(null);
  protected readonly chainError = signal<string | null>(null);
  protected action = '';
  protected readonly filterError = signal<string | null>(null);
  protected readonly empty = computed(
    () => !this.loading() && this.error() === null && this.events().length === 0,
  );

  ngOnInit(): void {
    void this.load(true);
  }

  protected apply(): void {
    const value = this.action.trim().toUpperCase();
    if (value !== '' && !ACTION_PATTERN.test(value)) {
      this.filterError.set(
        'Use capital letters, digits and underscores, for example ACCESS_DENIED.',
      );
      return;
    }
    this.filterError.set(null);
    this.action = value;
    void this.load(true);
  }

  protected more(): void {
    void this.load(false);
  }

  protected async load(reset: boolean): Promise<void> {
    if (this.loading()) {
      return;
    }
    this.loading.set(true);
    this.error.set(null);
    try {
      const current = reset ? [] : this.events();
      const before = current.length > 0 ? current[current.length - 1].seq : undefined;
      const page = await firstValueFrom(
        this.api.events({ action: this.action || undefined, before }),
      );
      this.events.set([...current, ...page]);
      this.hasMore.set(page.length === PAGE_SIZE);
    } catch (error) {
      this.error.set(problemMessage(error));
    } finally {
      this.loading.set(false);
    }
  }

  protected async verify(): Promise<void> {
    this.chain.set(null);
    this.chainError.set(null);
    try {
      this.chain.set(await firstValueFrom(this.api.verifyChain()));
    } catch (error) {
      this.chainError.set(problemMessage(error));
    }
  }

  protected detailPairs(event: AuditEvent): [string, string][] {
    return Object.entries(event.details ?? {});
  }
}
