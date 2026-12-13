# Roles and access rights: design and threat model

Written before the code, as HCP-ARCH-003 section 31.2 requires. Sources: HCP-PRD-001 section 5 (user groups) and
section 23.2 (authorization), HCP-ARCH-003 section 12 (authorization model) and section 31, HCP-CLIN-002 sections 4 and
7 (professions, specimen, dispensing and result responsibilities).

The generated rights table is in [ACCESS_RIGHTS_MATRIX.md](ACCESS_RIGHTS_MATRIX.md). It is produced from the code and
a test fails if the two differ.

## 1. The model (four kinds of identity)

| Kind | Who | Where it is held | How it is checked |
|---|---|---|---|
| **Platform role** | Super admin, admin, verification officer, clinical reviewer, support agent, compliance officer, DPO/security officer | `identity.user_roles`, granted by an administrator | Role from the database; applies only with a second factor (MFA) |
| **Profession** | Doctor, dentist, nurse, midwife, pharmacist, laboratorian, lab technician, radiographer, physiotherapist | The professional registry, after verification | Verified status and licence; **and** a care relationship or assignment for patient data |
| **Facility role** | Owner, admin, staff | `facilities.facility_members`, one row per facility | Membership of that facility, never a client-supplied id |
| **Patient** | Anyone with a patient profile | Derived from owning a profile | Own record only; delegated access for dependants is limited to booking |

Doctor means `MEDICAL_PRACTITIONER`, laboratorian means `LABORATORY_PRACTITIONER`. A lab technician is a separate
profession so that result authorisation can be refused to them (HCP-CLIN-002: specimen handling, test performance and
result authorisation are separate, explicitly assigned responsibilities).

## 2. Decisions

| # | Decision | Reason |
|---|---|---|
| R1 | One catalogue of permissions, one table of who holds which. **Default deny**: a role or profession missing from the table has no rights, and a test fails the build if one is missing | HCP-ARCH-003 section 12 |
| R2 | **Super admin** exists only to manage administrators: grant and remove admin and super-admin roles. It has no clinical, audit or verification rights | PRD section 5: the platform administrator has no default access to clinical content. Splitting the tier means one compromised admin cannot create more admins |
| R3 | **Admin** manages staff accounts and the other staff roles. It cannot grant or remove admin-tier roles and cannot suspend an admin-tier account | Prevents privilege escalation by a single admin |
| R4 | Nobody changes their own roles or status. The last super admin cannot be removed or suspended | Existing rule extended; avoids lock-out and self-promotion |
| R5 | **Auditors are not administrators in the same account**: not enforced as a hard rule yet (see section 4) | Separation of duties |
| R6 | No platform role can read patient records, prescribe, dispense or authorise results. The clinical reviewer may review clinical safety cases only, with a documented purpose | PRD section 5 |
| R7 | Every permission on patient data is **care-relationship scoped**: holding a profession is never enough | PRD section 23.2: a professional must not see every patient |
| R8 | Prescribing: doctor and dentist only. Dispensing: pharmacist only. Authorising a laboratory result: laboratorian only. A lab technician handles specimens and performs tests but cannot authorise. A pharmacist cannot prescribe; a doctor cannot dispense | Regulatory scope, HCP-CLIN-002 |
| R9 | **Facility owner** holds everything an admin holds, and alone manages the facility's admins. **Admin** manages profile, branches, licences and affiliations. **Staff** do assigned operational tasks only. The creator of a facility becomes its owner | PRD section 5 |
| R10 | Platform roles (and the rights derived from them) count only for a token with a second factor | See MFA_THREAT_MODEL.md |
| R11 | Rights for clinical actions are defined and tested now but are enforced by endpoints only when those endpoints exist (booking, encounters, prescriptions, laboratory) | Those phases are not built; defining them now keeps later endpoints from inventing rights |

## 3. Abuse scenarios (STRIDE)

| # | Threat | STRIDE | Control | Test |
|---|---|---|---|---|
| A1 | An admin grants themselves or a friend admin or super-admin rights | E | Only a super admin manages admin-tier roles; nobody changes their own roles | `RoleManagementIT`, `AccessMatrixTest` |
| A2 | The only super admin is suspended or removed, locking everyone out | D | Last-holder rule for super admin and admin | `RoleManagementIT` |
| A3 | A staff role is used on a password-only token | E | Roles dropped unless MFA | `MfaEnforcementIT` |
| A4 | A platform role reads clinical content (for example an admin reading a diagnosis) | I | No platform role holds a clinical permission; tested as an invariant | `AccessMatrixTest` |
| A5 | A lab technician authorises a result, a pharmacist prescribes, a doctor dispenses | E, T | Permission table: each of these has exactly the allowed holders | `AccessMatrixTest` |
| A6 | A professional reads a patient they do not treat | I (IDOR) | Patient-data permissions are care-relationship scoped | `AccessMatrixTest` (scope), future endpoint tests |
| A7 | A new role is added to the code and silently gets no check or too many rights | E | Every role, profession and facility role must appear in the table or the build fails | `AccessMatrixTest` |
| A8 | The documentation drifts from the code | R | The document is generated and compared in a test | `AccessMatrixDocumentTest` |
| A9 | Facility staff act in another facility | E | Membership lookup by authenticated user and the facility in the path; other facilities answer 404 | `FacilityFlowIT`, `FacilityDetailsIT` |
| A10 | A facility admin changes the owner or removes them | E | Admin management is owner-only in the table; no endpoint exists yet | `AccessMatrixTest` |
| A11 | A client sends `role`, `isOwner` or `isAdmin` in a body | E (mass assignment) | Request bodies reject unknown fields | `IdentityAuthorizationIT`, existing tests |

## 4. Not covered yet (recorded so it is not mistaken for done)

- **Separation of duties between admins and auditors** (R5): one person can hold both. Needs a decision on how small
  teams work; recorded as a risk.
- **Time-bound privileged access and break-glass** (PRD section 5, section 31.10): not built; needs the clinical
  endpoints and an alerting channel.
- **Facility duty assignment** (specimen handling, test performance, result authorisation, dispensing per person): the
  rights exist in the table; assigning a duty to a staff member and checking the profession behind it comes with the
  laboratory and pharmacy modules, because it needs the professional registry and the facility registry to talk, which the
  module rules only allow through an event or a port.
- **Delegated access for dependants beyond booking**: needs proof of authority and evidence storage.
