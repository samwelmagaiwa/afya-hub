# API changelog

Every endpoint is versioned in the path (`/api/v<N>`). Adding an optional field or a new endpoint stays in the current
version. Removing or renaming a field, changing a type or meaning, or rejecting input that used to be valid is a
breaking change: it gets a new version, the old version keeps working and is marked deprecated (`Deprecation` and
`Sunset` headers) with its retirement date recorded here. An architecture test fails the build if a controller is not
mounted under `/api/v<N>`.

## v1 (current)

| Area | Endpoint | Who |
|---|---|---|
| Public | `GET /api/v1/public/emergency-guidance?lang=sw\|en` | anyone, no sign-in |
| Account | `GET /api/v1/users/me` | signed-in user |
| Account administration | `GET /api/v1/admin/users/by-subject/{subject}`, `PUT`/`DELETE /api/v1/admin/users/{userId}/roles/{role}`, `POST`/`DELETE /api/v1/admin/users/{userId}/suspension` | platform administrator |
| Patient | `POST`/`GET /api/v1/patients/me`, `GET /api/v1/patients/me/identity` | the patient themself |
| Professional | `POST /api/v1/professional-registry/lookups`, `POST /api/v1/professionals/submissions`, `GET /api/v1/professionals/me`, `POST /api/v1/professionals/me/resubmission` | the applicant |
| Professional verification | `GET /api/v1/admin/professional-verifications`, `GET …/{id}`, `POST …/{id}/decision`, `POST …/{id}/suspension` | verification officer |
| Facility | `POST /api/v1/facilities`, `GET /api/v1/facilities/mine`, `GET /api/v1/facilities/{id}`, `POST`/`GET /api/v1/facilities/{id}/affiliations`, `POST …/affiliations/{affiliationId}/decision` | facility members; affiliation request by a professional |
| Facility verification | `GET /api/v1/admin/facility-verifications`, `POST …/{id}/decision`, `POST …/{id}/suspension` | verification officer |
| Facility details | `GET /api/v1/facilities/search`, `POST /api/v1/facilities/{id}/licences`, `PATCH /api/v1/facilities/{id}/profile`, `GET /api/v1/facilities/{id}/changes`, `POST`/`GET /api/v1/facilities/{id}/branches`, `POST …/branches/{branchId}/closure` | signed-in user (search), facility members and administrators |
| Facility licence review | `POST /api/v1/admin/facility-verifications/{id}/licences/{licenceId}/decision` | verification officer |
| Consent | `GET`/`POST /api/v1/patients/me/consents` | the patient themself |
| Dependants | `POST`/`GET /api/v1/patients/me/dependants`, `GET …/{dependantId}/identity`, `DELETE …/{dependantId}` | the patient themself |
| Discovery | `GET /api/v1/discovery/facilities`, `GET /api/v1/discovery/providers` | any signed-in person (30 requests a minute, both searches together) |
| Facility services | `PUT`/`GET /api/v1/facilities/{id}/services` | facility owner or administrator (change); members and verification officers (read) |
| Appointments | `POST`/`GET /api/v1/professionals/me/availability`, `DELETE …/availability/{slotId}`, `GET /api/v1/professionals/me/appointments` | the signed-in professional (verified and current) |
| Appointments | `GET /api/v1/discovery/providers/{providerId}/slots` | any signed-in person (shares the discovery limit) |
| Appointments | `POST`/`GET /api/v1/appointments`, `GET …/{id}`, `POST …/{id}/cancel` | the patient who booked it (a guardian for a dependant); cancel also by the assigned professional |
| Appointments | `POST /api/v1/appointments/{id}/decision`, `POST …/{id}/outcome` | the assigned professional |
| Audit | `GET /api/v1/audit/events`, `GET /api/v1/audit/chain-verification` | compliance officer, DPO / security officer |

Errors use one JSON contract (RFC 9457 problem details): 400 invalid input, 401 not signed in, 403 not allowed,
404 not found (also used when the caller may not know the resource exists), 409 conflict, 411/413 body limits,
422 rule violated, 429 rate limited, 500 generic with a reference. The full contract, with schemas, examples and the rules per route, is in [openapi-v1.yaml](openapi-v1.yaml) (OpenAPI 3.1); a test keeps it in step with the code.

`POST /api/v1/facilities` and `POST /api/v1/patients/me/dependants` accept an optional `Idempotency-Key` header. `POST /api/v1/appointments` requires it.

Before v1 is released: the affiliation request (`POST /api/v1/facilities/{id}/affiliations`) now also requires
`startDate`, `workArrangement` and `current` (and `endDate` when not current). That would be a breaking change once
clients exist; no client uses v1 yet, so it was made in place.

Also before v1 is released, made in place because no client uses v1 yet:

- Roles. New role value `SUPER_ADMIN`. Account administration is open to a super admin or a platform admin; only a super
  admin may grant, remove or suspend an admin-tier account (`SUPER_ADMIN`, `PLATFORM_ADMIN`).
- `GET /api/v1/users/me` lists the roles that apply to the current token. A staff role is not listed, and not applied,
  on a token that does not show a second factor (`acr` 2 or higher).
- Facility membership. The person who registers a facility is its `OWNER` (`myRole` was `ADMIN`). `ADMIN` and `STAFF`
  keep their meaning; there is exactly one active owner per facility.
- Profession. New value `LABORATORY_TECHNICIAN`.


## Changes by phase

What a client can see changed in each completed phase, in addition to the endpoint table above. Every phase and every
fix that changes what a client sees gets an entry here and, where a route or schema changed, in
[openapi-v1.yaml](openapi-v1.yaml), in the same pull request.

### Phase 3: appointments and booking

- New endpoints: see the `Appointments` rows above (11 operations).
- `POST /api/v1/appointments` **requires** the `Idempotency-Key` header (`422` without it). Elsewhere the header is optional.
- A slot that is gone, past, withdrawn, or whose provider or facility is no longer verified is `404`, the same as one
  that does not exist; a slot someone else booked first is `409`.
- Limits: 20 booking attempts a minute per user; slot search shares the discovery read limit; at most 5 upcoming
  appointments per patient and 300 open slots per professional (`422`).
- Appointment responses show the patient by public reference only, never by name or internal id.
- Fix, applies to every endpoint: a query or path value of the wrong type (for example `?from=junk` or a path id that is
  not a UUID) returns `400` with `fields` naming the parameter. Before, the message repeated the submitted value.

### Phase 2: discovery, and the endpoint hardening

- New endpoints: `Discovery` and `Facility services` rows above.
- Every `/api/v1/admin/**` and `/api/v1/audit/**` route answers `403` to a caller who holds no platform role, before the
  request body is read. Before, a malformed body could get `400` first.
- The `/actuator` index page is no longer served; the response headers now include `Permissions-Policy`.
