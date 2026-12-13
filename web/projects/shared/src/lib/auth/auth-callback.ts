import { ChangeDetectionStrategy, Component, OnInit, inject, signal } from '@angular/core';
import { Router } from '@angular/router';
import { AuthService } from './auth.service';

/** The page Keycloak returns to. It completes sign-in once and moves on; a failure ends here with a retry button. */
@Component({
  selector: 'afya-auth-callback',
  changeDetection: ChangeDetectionStrategy.OnPush,
  template: `
    @if (failed()) {
      <p role="alert">Sign-in could not be completed.</p>
      <button type="button" (click)="retry()">Try again</button>
    } @else {
      <p>Signing you in…</p>
    }
  `,
})
export class AuthCallback implements OnInit {
  private readonly auth = inject(AuthService);
  private readonly router = inject(Router);
  protected readonly failed = signal(false);

  async ngOnInit(): Promise<void> {
    try {
      const next = await this.auth.completeSignIn();
      await this.router.navigateByUrl(next, { replaceUrl: true });
    } catch {
      this.failed.set(true);
    }
  }

  protected retry(): void {
    void this.auth.signIn('/');
  }
}
