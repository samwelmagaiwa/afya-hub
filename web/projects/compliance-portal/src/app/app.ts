import { ChangeDetectionStrategy, Component, inject } from '@angular/core';
import { RouterOutlet } from '@angular/router';
import { AuthService } from 'shared';

@Component({
  imports: [RouterOutlet],
  selector: 'compliance-root',
  changeDetection: ChangeDetectionStrategy.OnPush,
  styleUrl: './app.scss',
  templateUrl: './app.html',
})
export class App {
  protected readonly auth = inject(AuthService);

  protected signOut(): void {
    void this.auth.signOut();
  }
}
