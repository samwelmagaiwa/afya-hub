# backend-api: the Spring Boot API

Java Spring Boot 4.2.0 on Java 25: a modular monolith (domain-driven design, hexagonal, event-driven). One schema per module in one PostgreSQL/PostGIS database.
Modules live under `src/main/java/tz/healthcare/modules`: identity, patient, professional, facility, discovery, appointment, encounter, clinical, nursing, laboratory, radiology, pharmacy, telehealth, emergency, payment, followup, notification, integration, compliance.
Shared code is in `tz.healthcare.shared` (security, error contract, api).
See `docs/03_System_Architecture_and_Database_Design.md` sections 20 to 31.

## Run the tests

    ./mvnw test -Dtest='SecurityBaselineTest,JwtValidationTest,Architecture*Test'   # no Docker needed
    ./mvnw verify                                                               # everything; starts PostGIS, Redis and RabbitMQ with Testcontainers (needs Docker)

The security tests are described in `docs/security/BASELINE_SECURITY_REPORT.md`.

## Configuration

Settings come from environment variables, or from an optional `backend-api/.env` (copy `.env.example`; Git-ignored; environment variables win over it). No host or URL is set in code; there are no secrets in the repository. Variables without a default are mandatory, and the app refuses to start without them:
`DB_URL`, `DB_USER`, `DB_PASSWORD`, `REDIS_HOST`, `RABBITMQ_HOST`, `RABBITMQ_USER`, `RABBITMQ_PASSWORD`, `KEYCLOAK_ISSUER_URI`.
Optional: `FLYWAY_USER`/`FLYWAY_PASSWORD` (separate migration account), `SERVER_PORT`, `RABBITMQ_VHOST` (default `/`; the dev stack uses `afya`), `REDIS_PASSWORD`, `JWT_AUDIENCE` (default `afya-api`), `CORS_ALLOWED_ORIGINS`, `REDIS_*`, `RABBITMQ_*`.

## What the baseline does

Stateless bearer-token API; every request except `/actuator/health` needs a valid token (signature, issuer, audience, expiry); strict CORS allow-list; security headers; one RFC 9457 error contract with no internals; Flyway migrations create the module schemas.
