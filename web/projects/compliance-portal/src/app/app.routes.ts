import { Routes } from '@angular/router';
import { AuthCallback, Forbidden, roleGuard, signedInGuard } from 'shared';

export const routes: Routes = [
  { path: 'auth/callback', component: AuthCallback },
  { path: 'forbidden', component: Forbidden },
  {
    path: 'audit',
    // Guards only decide what to show; the backend checks the role on every call.
    canActivate: [signedInGuard, roleGuard('COMPLIANCE_OFFICER', 'DPO_SECURITY_OFFICER')],
    loadComponent: () => import('./features/audit-logs/audit-page').then((m) => m.AuditPage),
  },
  { path: '', pathMatch: 'full', redirectTo: 'audit' },
  { path: '**', redirectTo: 'audit' },
];
