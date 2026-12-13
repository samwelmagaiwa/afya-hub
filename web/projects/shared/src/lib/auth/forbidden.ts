import { ChangeDetectionStrategy, Component } from '@angular/core';

@Component({
  selector: 'afya-forbidden',
  changeDetection: ChangeDetectionStrategy.OnPush,
  template: `
    <h1>No access</h1>
    <p>
      Your account cannot use this portal. If you think this is a mistake, contact the platform
      administrator.
    </p>
  `,
})
export class Forbidden {}
