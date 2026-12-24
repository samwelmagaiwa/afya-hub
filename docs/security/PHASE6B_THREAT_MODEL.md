# Phase 6, slice B: threat model (medicine catalogue, pharmacy stock and medicine search)

Written before the code, as HCP-ARCH-003 section 31.2 requires. Sources: PRD section 11 (catalogue fields; "inventory is branch-specific
and batch-aware"; "capture expiry and recall/withdrawal status"), DISC-07 and DISC-08 ("stale inventory must not be represented as
guaranteed stock"), the PRD risk "stale pharmacy stock: timestamp stock updates; expire stale availability", clinical specification
section 11 ("recall controls"), and specification line "threat model ... pharmacy stock manipulation". Risk level: **High** (wrong or
recalled medicine reaching a patient; false availability sending a sick person across town).

## 1. Scope

A platform medicine catalogue; each verified pharmacy's own batch stock with price; recalls; search for a medicine and for the pharmacies
that say they have it.

Out of scope: orders, reservation, payment and delivery (slice C); controlled medicines (never listed); importing a regulator's catalogue
(none licensed yet); dosage or interaction advice; bulk upload.

## 2. Assets

| Data | Sensitivity | Why |
|---|---|---|
| Catalogue entries, recalls | integrity is critical | a wrong entry or a missed recall harms patients |
| Stock, batch, expiry, price | integrity high, commercially private quantities | false stock or price misleads; exact quantities are the pharmacy's own |
| What a person searched for, and from where | health information | it can name a condition and place a person |

## 3. Entry points

Catalogue: `POST /api/v1/admin/medicines`, `POST /api/v1/admin/medicines/{id}/approval`, `POST /api/v1/admin/medicines/{id}/withdrawal`,
`POST /api/v1/admin/medicines/{id}/recalls`, `GET /api/v1/admin/medicines`.
Stock: `PUT /api/v1/pharmacies/{facilityId}/stock`, `GET /api/v1/pharmacies/{facilityId}/stock`.
Search: `GET /api/v1/medicines`, `GET /api/v1/medicines/{id}/availability`.

## 4. Attackers and abuse cases

A pharmacy inflating stock or showing a price it will not honour; a staff member of one pharmacy editing another's stock; one person
adding a harmful or controlled product alone; recalled or expired batches still offered; a scraper harvesting every pharmacy's stock and
prices; someone reading what others searched for; wildcard or injection input in the search text.

## 5. Decisions

- **D1 Two people for a catalogue entry.** A reviewer with `SERVICE_CATALOGUE_AUTHOR` adds it as a draft; a **different** person with
  `SERVICE_CATALOGUE_APPROVE` makes it active. Only active entries can be stocked or found. Platform rights count only with a second
  factor.
- **D2 Controlled and restricted products are never offered.** They may be recorded for reference but cannot be stocked, searched or
  shown.
- **D3 No invented clinical data.** The platform ships an empty catalogue; entries come from the reviewers.
- **D4 Stock belongs to the pharmacy.** Only an active member of that verified pharmacy whose role holds `FACILITY_STOCK_UPDATE` reads or
  writes its stock; anyone else gets `404`. The facility id in the path is checked against the caller's membership, never trusted.
- **D5 Batch and expiry are required.** One row per pharmacy, medicine and batch. An expiry in the past is refused; an expired row is
  never offered. Quantity and price are bounded whole numbers.
- **D6 Every change is kept.** Each write appends who set what to an append-only history; the current row carries `verified_at`.
- **D7 Recalls win.** A recalled batch or a withdrawn product is never offered, cannot be stocked again, and **cannot be dispensed**
  (the check is added to slice A's dispensing). A recall cannot be undone. A prescription line is free text, so dispensing matches on
  the batch number alone: a dispensing naming any recalled batch number is refused. This errs on the side of refusing.
  Batch numbers are compared on letters and digits only, so another way of typing a recalled number does not get past.
- **D8 Stale is not stock.** Availability carries the time the pharmacy last confirmed it, is marked stale after 24 hours and is not
  offered after 7 days. These two limits are proposals for the owner.
- **D9 Search shows the minimum.** Available or not, never the quantity, batch or expiry. Only verified facilities that run a pharmacy.
  At most 50 results within at most 50 km.
- **D10 Searches are not recorded.** The text and the position are used for the one query, are not stored, logged or audited. (A
  reverse proxy must not log query strings; an operations note.)
- **D11 Input is narrow.** Search text 3 to 60 characters, escaped for `LIKE` and always a bound parameter; names and strengths are plain
  text with length limits; enums are closed sets.
- **D12 Sign-in and rate limits.** Every route needs a signed-in user; search and stock writes have lower per-user limits.
- **D13 Audit.** Catalogue changes, recalls and stock writes are audited with ids and counts.

## 6. STRIDE

| Threat | Impact / likelihood | Control | Test |
|---|---|---|---|
| S: claim to belong to a pharmacy | High / medium | D4 | member of another pharmacy gets 404; patient refused |
| T: add or alter a medicine alone | High / low | D1 | author cannot approve their own; pharmacist and admin of a facility refused |
| T: stock manipulation | Medium / medium | D4, D5, D6 | history row per write; bounds; history cannot be rewritten by the module role |
| T: recalled or expired medicine offered or dispensed | High / medium | D5, D7 | recalled batch vanishes from search and is refused at dispensing |
| R: "we never listed that" | Low / medium | D6, D13 | history and audit rows |
| I: who searched for what | High / low | D10 | no audit row or table holds the search |
| I: competitors read quantities | Medium / medium | D9 | search response has no quantity or batch |
| D: scraping or flooding | Medium / medium | D9, D12 | limits configured; size bounds |
| E: facility member manages the catalogue | High / low | D1 rights are platform rights | 403 |

## 7. Accepted limits (to be decided by the owner)

- Stock is what a pharmacy says; the platform cannot see the shelf. The person is told to confirm with the pharmacy before travelling.
- No regulator product register or price rule is applied yet.
- Freshness limits (24 hours, 7 days) need confirmation.
- A pharmacist who is only affiliated (not a facility member) cannot update stock.
