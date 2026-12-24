# infrastructure

Local development stack (Docker Compose), configuration as code and, later, the gateway, monitoring and Kubernetes manifests.

## Start the development stack

```
bash infrastructure/scripts/generate-dev-env.sh        # once: random secrets into docker/.env (ignored by Git)
cd infrastructure/docker
docker compose --env-file .env -f docker-compose.yml -f docker-compose.dev.yml up -d
docker compose --env-file .env -f docker-compose.yml -f docker-compose.dev.yml down      # stop (add -v to delete the data)
```

| Service | Image (pinned) | Dev address (loopback only) |
|---|---|---|
| PostgreSQL + PostGIS | `postgis/postgis:17-3.7` | `127.0.0.1:5433` |
| Redis | `redis:8.6.10-alpine` | `127.0.0.1:6380` (password required) |
| RabbitMQ | `rabbitmq:4.4.1-management-alpine` | `127.0.0.1:5673`, console `127.0.0.1:15673`, vhost `afya` |
| Keycloak | `quay.io/keycloak/keycloak:26.8.2` | `http://127.0.0.1:8180`, realm `afya` |

Ports differ from the defaults so the stack does not clash with other local containers.

## What is already secured

- Exact image versions; `no-new-privileges`; capabilities dropped; read-only root filesystem where the image allows it.
- Nothing is published except on `127.0.0.1`, and only by the dev overlay file.
- URLs and ports live in `.env` files, never in code: `docker/.env` (portal origins used by the Keycloak realm, published ports, bind address), `backend-api/.env` (hosts and issuer) and `web/.env` (public URLs only). The realm file refers to `${PORTAL_*_ORIGIN}` and `${MOBILE_REDIRECT_URI}`, which Compose passes from `docker/.env`; use exact origins, never `*`.
- Every secret comes from `docker/.env`; a missing value stops Compose. `.env` is Git-ignored, `.env.example` is committed.
- PostgreSQL roles (no superusers; every role has a connection limit): `afya_migrator` (Flyway: may create schemas and tables), one `afya_m_<schema>` login role per module (reads and writes only its own schema; cannot change any schema), `afya_app` (connection and health checks only; no data rights) and `keycloak` (its own database only). Each module role has its own generated password in `.env`. `backend-api/src/test/.../DatabaseRoleIsolationTest` proves this against the real init script.
- Keycloak realm `afya` is imported from `keycloak/realm-config/afya-realm.json`: Authorization Code with PKCE (S256) for the five portals and `afya-mobile`; no password grant anywhere (the one direct grant, on `afya-mobile`, is bound to the phone-code flow and reads no password; see below); brute-force protection on; 5-minute access tokens with rotating refresh tokens; every access token carries the audience `afya-api`; the roles are patient, professional, facility_admin, platform_admin, support_agent, compliance_officer. The realm has no users and no credentials.

## Phone sign-in (patients)

`keycloak/phone-otp` adds one step to Keycloak; Compose builds the `afya-keycloak` image from it (`docker compose build keycloak`).
Set the same `AUTH_OTP_INTERNAL_KEY` (32 random characters or more) in `docker/.env` and `backend-api/.env`, and `AFYA_OTP_BACKEND_URL`
in `docker/.env`. A realm that was imported before this change is not updated by a restart: the flow, the client binding and the user
profile must be imported into a fresh Keycloak database or applied by hand. The gateway must never publish `/api/v1/internal/**`.

For development only, `AUTH_OTP_SANDBOX_SMS_ENABLED=true` writes messages to a table instead of sending them. Read the newest one with:

```
docker compose exec postgres psql -U postgres -d afya -c "select phone_mask, body from identity.sandbox_sms order by id desc limit 1"
```

## Running the API against the stack

Copy `backend-api/.env.example` to `backend-api/.env` (Git-ignored) and fill the passwords from `docker/.env`; the API reads that file at start, and real environment variables still win. Every host, port and URL is in that file; the application has no `localhost` default (a missing host stops it). Then `./mvnw spring-boot:run` in `backend-api`.

## Not done yet

- **Object storage.** MinIO's official community images are no longer published, so no S3-compatible service is in the stack yet. Decide between a maintained alternative (for example SeaweedFS or Garage) and a cloud S3 bucket before the document features (Phase 2 onward).
- Production and staging Compose or Kubernetes files: TLS, fixed Keycloak hostname, secrets manager, backups. The dev overlay must never be used on a server.
- Gateway (`gateway/`), monitoring (`monitoring/`), `redis/` and `rabbitmq/` config folders are empty placeholders.
- Realm hardening still open: MFA for staff roles, email verification and SMTP, the production redirect URIs, and the `afya-api` roles-to-permissions mapping.
