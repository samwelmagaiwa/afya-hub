# web: the Angular workspace

One Angular 22 workspace with five separately built portals that share the library in `projects/shared`:
admin-portal, facility-portal, provider-portal, support-portal, compliance-portal.
Each portal has its own build, deployment target and Keycloak client. They are static files and can be served from one web host or CDN on separate subdomains.

Requires Node `^22.22.3` or `^24.15.0` (Angular CLI 22). The machine used to generate this workspace had Node 22.17, so the CLI was run through `npx -p node@24`.

```
npm ci
npm run build          # builds shared, then every portal
npm test               # runs every project's tests once
npm run start:admin-portal   # also: facility, provider, support, compliance
```

Authentication (Keycloak, Authorization Code with PKCE), the API client and the design tokens go in `projects/shared`.
See HCP-UX-004 sections 23 to 25 and HCP-ARCH-003 section 31 (security engineering standard).

## Configuration (URLs)

No URL is written in code. Copy `.env.example` to `.env` (Git-ignored): `WEB_KEYCLOAK_ISSUER` and `WEB_API_BASE_URL`.
`scripts/write-environments.mjs` turns them into each portal's generated `src/environments/environment.ts` (not committed);
`npm start`, `npm run build` and `npm test` run it first. A browser bundle is public: the script refuses secret-looking
names, credentials in a URL and, with `npm run build:release`, any URL that is not https. The Angular dev-server
Content-Security-Policy in `angular.json` is loopback-only and static; production sets its own CSP at the web server, listing
the same issuer and API origins.
