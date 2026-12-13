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
| Audit | `GET /api/v1/audit/events`, `GET /api/v1/audit/chain-verification` | compliance officer, DPO / security officer |

Errors use one JSON contract (RFC 9457 problem details): 400 invalid input, 401 not signed in, 403 not allowed,
404 not found (also used when the caller may not know the resource exists), 409 conflict, 411/413 body limits,
422 rule violated, 429 rate limited, 500 generic with a reference. The full contract, with schemas, examples and the rules per route, is in [openapi-v1.yaml](openapi-v1.yaml) (OpenAPI 3.1); a test keeps it in step with the code.
