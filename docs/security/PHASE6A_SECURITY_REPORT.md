# Phase 6, slice A: security report (dispensing against a digital prescription)

Threat model: [PHASE6A_THREAT_MODEL.md](PHASE6A_THREAT_MODEL.md), written before the code. Labels follow the project's security policy:
**verified** (a test ran and passed), **implemented, not tested**, **not implemented**, **blocked**.

## What was built

Seven endpoints (tag *Pharmacy*): the patient shares one active prescription with one verified pharmacy, sees it and withdraws it; a
verified pharmacist approved there lists what is waiting, opens it, records what was dispensed or rejects it. Migration `V25`, module
role `afya_m_pharmacy`, one new right (`PRESCRIPTION_SHARE_OWN`, patient only) and one new internal port (`PrescriptionDirectory`).

## Sensitive data and attack surface

Prescription items stay in the clinical module and are read through the port only after the caller is authorized. The pharmacy schema
stores no medicine name; dispensed lines (quantity, batch, expiry) are encrypted per row. No patient name is returned to a pharmacy.

## Controls and their evidence

| Control | State | Test |
|---|---|---|
| Every route needs a sign-in | verified | `PharmacySecurityIT.withoutASignInEveryRouteIs401` |
| Only the booker (or guardian in force) shares, sees, withdraws | verified | `anotherPatientCannotShareSeeOrWithdraw`, `aGuardianSharesForADependant_onlyWhileTheAuthorityIsInForce` |
| Only a verified pharmacist approved at the named pharmacy | verified | `onlyAVerifiedPharmacistMayUseTheCounter`, `aPharmacistOfAnotherPharmacySeesNothing` |
| Suspension of the pharmacist or pharmacy takes effect at once | verified | `aPharmacistWhoseVerificationOrPharmacyIsWithdrawnLosesAccessAtOnce` |
| Never more than prescribed, across pharmacies and at once | verified | `theLimitHoldsAcrossPharmacies`, `twoDispensingsAtOnce_cannotExceedThePrescription` |
| Replay dispenses once | verified | `aRepeatedRequestDispensesOnce` |
| Cancelled prescription and expired share are closed | verified | `aCancelledPrescription_cannotBeSharedOrDispensed`, `anExpiredShare_isClosedToTheCounter` |
| Pharmacist cannot dispense their own share | verified | `aPharmacistCannotDispenseTheirOwnPrescription` |
| Input: bad batch (including SQL and markup), expired batch, wrong line, extra fields | verified | `badInputIsRefused_andNothingIsWritten` |
| Dispensed lines encrypted at rest | verified | `whatWasDispensedIsStoredEncrypted` |
| History cannot be rewritten; module role reads no other schema | verified | `DatabaseRoleIsolationTest.pharmacyModuleRole_...` |
| Rate limits on shares and counter reads | implemented, not tested | configuration in `application.yml`; the filter itself has its own tests |
| Audit entries for every read and write | implemented, not tested | no test reads the audit rows for this module |

All SQL uses bound parameters.

## Full backend run

`./mvnw verify`: 626 tests, 624 passed, including all 17 pharmacy tests. Two older tests outside this slice failed in that run and passed
when run again on their own (13 of 13): a per-minute rate limit count (`PayoutLimitsIT`) and a `403` while setting up `NursingRecordIT`.
They are intermittent and worth fixing separately.

## Not implemented

Medicine catalogue, stock and search; orders, reservation, price and payment; delivery; substitution; paper prescription upload;
notifications; web and mobile screens.

## Remaining risks (owner: product and security; review before the pharmacy pilot)

The five accepted limits in section 7 of the threat model. The most significant: facility verification is not a separate Pharmacy Council
premises licence check, and the person at the counter is identified by the pharmacist, not by the platform.

## Not run

Dependency and container scans (Trivy), Semgrep, Gitleaks, ZAP, load and penetration tests.
