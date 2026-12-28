# Access rights matrix

Generated from `AccessMatrix.java`. Do not edit by hand: `AccessMatrixDocumentTest` fails if this file and the code differ. Design and reasons: [ROLES_THREAT_MODEL.md](ROLES_THREAT_MODEL.md).

Yes means the holder has the permission. For anything on patient data the permission is only the first condition: the scope column says what else must be true. Default deny: anything not ticked is refused.

## Platform roles (held in the database, valid only with a second factor)

| Permission | Scope | Clinical | super admin | platform admin | verification officer | clinical reviewer | support agent | compliance officer | dpo security officer |
|---|---|---|---|---|---|---|---|---|---|
| `ADMIN_TIER_MANAGE` | global |  | yes |  |  |  |  |  |  |
| `USER_ACCOUNT_MANAGE` | global |  | yes | yes |  |  |  |  |  |
| `SUPPORT_CASE_HANDLE` | global |  |  |  |  |  | yes |  |  |
| `PAYMENT_OPS_VIEW` | global |  |  | yes |  |  | yes |  |  |
| `REFUND_REQUEST` | global |  |  |  |  |  | yes |  |  |
| `REFUND_DECIDE` | global |  |  | yes |  |  |  |  |  |
| `PAYMENT_EXCEPTION_RESOLVE` | global |  |  | yes |  |  |  |  |  |
| `PAYOUT_REVIEW` | global |  |  |  |  |  | yes |  |  |
| `PAYOUT_DECIDE` | global |  |  | yes |  |  |  |  |  |
| `PROFESSIONAL_VERIFY` | global |  |  |  | yes |  |  |  |  |
| `FACILITY_VERIFY` | global |  |  |  | yes |  |  |  |  |
| `CLINICAL_SAFETY_REVIEW` | purpose | yes |  |  |  | yes |  |  |  |
| `SERVICE_CATALOGUE_AUTHOR` | global |  |  |  |  | yes |  |  |  |
| `SERVICE_CATALOGUE_APPROVE` | global |  |  |  |  | yes |  |  |  |
| `AUDIT_READ` | global |  |  |  |  |  |  | yes | yes |
| `ACCESS_REVIEW` | global |  |  |  |  |  |  | yes | yes |
| `PRIVACY_REQUEST_MANAGE` | global |  |  |  |  |  |  |  | yes |
| `INCIDENT_MANAGE` | global |  |  |  |  |  |  |  | yes |

## Professions (verified professionals)

| Permission | Scope | Clinical | medical practitioner | dentist | nurse | midwife | pharmacist | physiotherapist | laboratory practitioner | laboratory technician | radiographer |
|---|---|---|---|---|---|---|---|---|---|---|---|
| `PAYOUT_MANAGE_OWN` | own |  | yes | yes | yes | yes | yes | yes | yes | yes | yes |
| `DISCOVERY_SEARCH` | global |  | yes | yes | yes | yes | yes | yes | yes | yes | yes |
| `PROFESSIONAL_PROFILE_MANAGE` | own |  | yes | yes | yes | yes | yes | yes | yes | yes | yes |
| `AFFILIATION_REQUEST` | own |  | yes | yes | yes | yes | yes | yes | yes | yes | yes |
| `AVAILABILITY_MANAGE` | own |  | yes | yes | yes | yes | yes | yes | yes | yes | yes |
| `APPOINTMENT_MANAGE_ASSIGNED` | care relationship |  | yes | yes | yes | yes | yes | yes | yes | yes | yes |
| `EARNINGS_VIEW_OWN` | own |  | yes | yes | yes | yes | yes | yes | yes | yes | yes |
| `PATIENT_RECORD_READ_ASSIGNED` | care relationship | yes | yes | yes | yes | yes |  | yes |  |  |  |
| `ENCOUNTER_DOCUMENT` | care relationship | yes | yes | yes | yes | yes |  | yes |  |  |  |
| `PRESCRIBE` | care relationship | yes | yes | yes |  |  |  |  |  |  |  |
| `PRESCRIPTION_READ_FOR_DISPENSING` | care relationship | yes |  |  |  |  | yes |  |  |  |  |
| `DISPENSE` | care relationship | yes |  |  |  |  | yes |  |  |  |  |
| `FOLLOW_UP_MANAGE` | care relationship | yes | yes | yes | yes | yes |  | yes |  |  |  |
| `TELECONSULT_CONDUCT` | care relationship | yes | yes | yes |  |  |  | yes |  |  |  |
| `NURSING_PROCEDURE_PERFORM` | care relationship | yes |  |  | yes | yes |  |  |  |  |  |
| `PHYSIOTHERAPY_TREAT` | care relationship | yes |  |  |  |  |  | yes |  |  |  |
| `LAB_ORDER_PLACE` | care relationship | yes | yes | yes |  |  |  |  |  |  |  |
| `LAB_ORDER_READ` | care relationship | yes |  |  |  |  |  |  | yes | yes |  |
| `LAB_SPECIMEN_HANDLE` | care relationship | yes |  |  |  |  |  |  | yes | yes |  |
| `LAB_TEST_PERFORM` | care relationship | yes |  |  |  |  |  |  | yes | yes |  |
| `LAB_RESULT_AUTHORISE` | care relationship | yes |  |  |  |  |  |  | yes |  |  |
| `IMAGING_ORDER_PLACE` | care relationship | yes | yes | yes |  |  |  |  |  |  |  |
| `IMAGING_ORDER_READ` | care relationship | yes |  |  |  |  |  |  |  |  | yes |
| `IMAGING_PERFORM` | care relationship | yes |  |  |  |  |  |  |  |  | yes |
| `IMAGING_REPORT` | care relationship | yes | yes |  |  |  |  |  |  |  |  |

## Facility roles (valid only inside the facility of the membership)

| Permission | Scope | Clinical | owner | admin | staff |
|---|---|---|---|---|---|
| `DISCOVERY_SEARCH` | global |  | yes | yes | yes |
| `FACILITY_VIEW` | facility |  | yes | yes | yes |
| `FACILITY_PROFILE_UPDATE` | facility |  | yes | yes |  |
| `FACILITY_LICENCE_SUBMIT` | facility |  | yes | yes |  |
| `FACILITY_BRANCH_MANAGE` | facility |  | yes | yes |  |
| `FACILITY_AFFILIATION_DECIDE` | facility |  | yes | yes |  |
| `FACILITY_STAFF_MANAGE` | facility |  | yes | yes |  |
| `FACILITY_ADMIN_MANAGE` | facility |  | yes |  |  |
| `FACILITY_CHECK_IN` | facility |  | yes | yes | yes |
| `FACILITY_STOCK_UPDATE` | facility |  | yes | yes | yes |

## Patient

| Permission | Scope | Clinical | patient |
|---|---|---|---|
| `DISCOVERY_SEARCH` | global |  | yes |
| `PATIENT_PROFILE_MANAGE` | own |  | yes |
| `DEPENDANT_MANAGE` | own |  | yes |
| `CONSENT_MANAGE` | own |  | yes |
| `PATIENT_RECORD_READ_OWN` | own | yes | yes |
| `FOLLOW_UP_RESPOND_OWN` | own | yes | yes |
| `PRESCRIPTION_SHARE_OWN` | own | yes | yes |
| `BOOKING_MANAGE_OWN` | own |  | yes |
| `PAYMENT_MANAGE_OWN` | own |  | yes |
| `TELECONSULT_JOIN_OWN` | own | yes | yes |

