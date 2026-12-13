import { AuthConfig } from 'shared';

/**
 * Development values. Public settings only: this file ships to browsers, so it must never hold a secret.
 * Production values (the real Keycloak realm and API origin) are set at deployment.
 */
export const environment: AuthConfig = {
  issuer: 'http://localhost:8180/realms/afya',
  clientId: 'compliance-portal',
  apiBaseUrl: 'http://localhost:8185',
};
