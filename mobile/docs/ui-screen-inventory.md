# Mobile UI screen inventory

Source: the 26 design images in the user's untracked folder `mobile/designes of ui` (`design one.png`, `design 2.jpg` to
`design 26.jpg`). That folder is not part of the repository and must never be committed.

Every image is a different third-party UI kit (MNH Care, HealthPocket, Axel Health and others) with its own palette.
The app follows **`design one.png` (MNH Care, blue)** for colours, shapes and the main patient flow, because it is the
kit that matches the real flow (welcome, sign-in, home, find, doctor profile, three-step booking, booked, my appointments,
profile). Its palette was measured from the image and lives in `lib/shared/design_system/afya_theme.dart` (`AfyaColors`:
primary `#0450D6`, background `#F7FAFF`, ink `#0B1033`, success `#06AF64`, and so on); the shared pieces (logo, soft
cards, hero banner, pill tabs, step indicator, flat 4-tab navigation) are in `lib/shared/widgets/design_widgets.dart`.
Wired screens keep design one's palette so the product reads as one product. Screens that exist only as layout from the *other* kits take their own kit's palette and widget arrangement (`lib/shared/widgets/kit_widgets.dart`: `KitPalette`, `KitScaffold`), in `kit_results_screens.dart`, `kit_care_screens.dart` and `kit_more_screens.dart`. They draw bars and dashes, never sample values.

Pictures: the kits' photos and artwork are redrawn as flat vector illustrations in code
(`lib/shared/widgets/illustrations.dart`: hospital scene on Welcome, a doctor on the Home banner, three onboarding
pictures). No image files are shipped, so nothing is downloaded or licensed.

Language: a Kiswahili / English switch (`lib/shared/widgets/language_switch.dart`) is on Welcome, Onboarding and Sign-in,
before any account exists, and in Profile. The choice applies at once and is remembered between launches
(`lib/core/storage/language_store.dart`, platform secure storage, one key holding `sw` or `en`). With no saved choice the
app follows the device language (English or Swahili) and otherwise starts in Swahili. The choice is not yet sent to the
server's `preferredLanguage`.

Deliberate differences from the images: photos, ratings, prices and other facts the API does not return are **not drawn
and not invented** (a drawn banner and initials stand in for photos); the design's in-app password and social-login
fields are **not built** (Keycloak hosts credentials; the SMS-code sign-in below is the one in-app credential, for patients); the font is the platform's Roboto, not the kits' typeface.

How to read the status column:

- **Wired**: built and connected to an endpoint that exists in `docs/api/openapi-v1.yaml` today.
- **Layout only**: built as a screen, clearly marked "Not available yet", makes **no** network call, invents no endpoint.
- **Not built**: no screen; the reason is given.

Shared visual language seen across the kits (used for the shared widgets): 8 px spacing grid, 16 to 24 px screen
padding, cards with 12 to 16 px radius and a hairline border or very soft shadow, pill status chips (green confirmed,
amber pending, red cancelled or abnormal), full-width primary button 48 to 56 px high, 48 px minimum tap target,
bottom navigation with 4 to 5 destinations (Home, Appointments, Search, Notifications, Profile), step indicators on
multi-step flows, 3-column time-slot chips and a horizontal day strip for booking.

## Per image

### design one.png: MNH Care, 12 screens (blue, white cards, rounded)

| # | Screen | Widgets and states | Backend | Status |
|---|---|---|---|---|
| 1.1 | Splash / welcome ("Your Health, Our Priority") | logo, hero, headline, primary "Get Started", text link "Learn more" | none | **Wired as** the welcome screen: "Get started" begins sign-in; "Learn more" opens the emergency guidance (public) |
| 1.2 | Sign in ("Welcome back") | phone or email field, password field with eye, forgot password, Sign in, social buttons (Google, Apple, Microsoft), "Sign up" link | `POST /auth/otp/challenges` then Keycloak token endpoint (SMS code); Keycloak Authorization Code + PKCE for professionals | **Wired as** a sign-in screen with the design-three toggle: **Mobile number** (patients: `+255 \|` field checked on the device, REQUEST OTP, then the code screen) and **Afya Hub ID** (professionals and staff: one button that opens the Keycloak page; their password and second factor are typed only there). In-app password fields and the social buttons are **not built** |
| 1.3 | Home | greeting + avatar + bell with badge, hero card "Book an appointment today", 5 quick actions (Book, My appointments, Lab results, Medical records, Consultation (virtual), More), Featured services banner, bottom nav | `GET /patients/me`, `GET /appointments`, `GET /notifications` (unread count) | **Wired** (greeting has no name: the name is encrypted identity data and is not fetched for a greeting). Lab results, virtual consultation: layout-only entries under "More" |
| 1.4 | Find a doctor | search field, category chips (All, Cardiology, ...), doctor rows with photo, specialty, rating, "Book" | `GET /discovery/providers` | **Wired**. Chips become profession and service filters from the API enums. Photo and rating are not in the API: initials avatar, no rating |
| 1.5 | Doctor profile | hero photo, name, specialty, rating, Available chip, stats (experience, patients, qualification), About, Working hours, "Book appointment" | provider result + `GET /discovery/providers/{id}/slots` | **Wired** from provider result (name, profession, facility, role at facility, verified chip). Stats, rating, about text, hours-per-provider are not in the API: omitted |
| 1.6 | Book appointment, step 1 of 3 | 3-step indicator, doctor row, date strip, time chips, "Next step" | slots | **Wired** (see booking flow below) |
| 1.7 | Appointment booked | success tick, summary card, "View appointment", "Back to home" | `POST /appointments` result | **Wired**. Copy says the request is sent to the provider, who has 12 hours to answer (the status is `PENDING_PROVIDER`, not "confirmed") |
| 1.8 | My appointments | tabs Upcoming / Past / Cancelled, cards with date, status chip, doctor, Reschedule and Cancel buttons | `GET /appointments`, `POST /appointments/{id}/cancel`, `POST /appointments/{id}/reschedule` | **Wired** |
| 1.9 | Queue status | live "A042" number, "now serving", progress dots | none (no queue in the API) | **Layout only** |
| 1.10 | Lab results | test name, status chip, results table with reference ranges, Download report | none | **Layout only** |
| 1.11 | Medical records hub | 2x2 tiles: Visit history, Prescriptions, Lab results, Radiology | `GET /patients/me/encounters` | **Wired** for Visit history and Prescriptions (`GET /patients/me/prescriptions`, `GET /prescriptions/{id}`); Lab results and Radiology lead to layout-only screens |
| 1.12 | Profile menu | avatar, name, patient ID, My profile, My appointments, Medical records, Notifications (badge), Settings, Help and support, About, Logout | `GET /patients/me`, `GET /patients/me/identity`, dependants, consents | **Wired** (Patient ID, identity, dependants, consents, language, help = emergency guidance, sign out). "About" shows the app version only |

### design 2.jpg: Login, Register, OTP verification (3 screens, light blue)

| Screen | Status |
|---|---|
| Login (phone or email, password, show password, Google) | **Wired as** the sign-in screen (see 1.2). In-app credential fields and Google button not built (identity provider page) |
| Register (full name, phone or email, password) | **Wired as** patient registration (`POST /patients/me`): legal name, date of birth, phone, language, privacy-notice acceptance. The phone field is pre-filled after a phone sign-in and takes local or international forms (`docs/phone-sign-in.md`, M10). The account itself (email, password) is created on the Keycloak page. A password field in the app is not built |
| OTP verification (6 digits, resend) | **Wired** (see design 3): six boxes, resend countdown, expiry, wrong-code and limit messages in Swahili and English. The login-with-password link of the design is not built |

### design 3.jpg: Login with mobile number, OTP entry, OTP resent (3 screens, indigo)

Phone sign-in follows the backend contract in `docs/api/openapi-v1.yaml` (tag "Phone sign-in"). Threats and rules: `docs/phone-sign-in.md`. Automated tests use fakes; a manual Android emulator run against the real backend and Keycloak passed on 2026-12-24 (sandbox SMS, no real provider).

| Screen | Status |
|---|---|
| Login account (Mobile number / ID tabs, +91 phone field, Request OTP, Google, Facebook, Apple, terms line) | **Wired**: the Mobile number / Afya Hub ID toggle, the `+255 \|` field (Tanzanian mobile only: nine digits starting 6 or 7, checked before any call) and REQUEST OTP (`POST /auth/otp/challenges`). Google, Facebook and Apple buttons are not built (no social login); the terms line is not shown |
| Verify number, 4 boxes, submit | **Wired** with **six** boxes (the server's code has 6 digits). SUBMIT sends the code to Keycloak's token endpoint, not to the API; five wrong codes or the code's five minutes end the attempt and a new code is asked for |
| OTP resent successfully | **Wired**: after a resend the picture changes to the tick and "A new code was sent"; the countdown and expiry restart |

### design 4.jpg: Personal details, height and pain areas (2 screens, beige)

| Screen | Status |
|---|---|
| "How tall are you?" ft/cm toggle, big number, BMI note, numeric keypad, Continue | **Layout only** (health questionnaire; no endpoint) |
| "Discomfort or pain in these areas?" multi-select cards with body figure, Continue | **Layout only** |

### design 5.jpg: Onboarding patient-assessment survey (4 screens, white and blue)

| Screen | Status |
|---|---|
| "Let's get to know you" (name, sex, age rows) | **Layout only**. The real registration (design 2) is wired; this survey adds fields the backend does not have (sex, conditions) |
| "What is your diagnosis" searchable radio list | **Layout only** |
| "What is your treatment" (pills + dose, diet, lifestyle) | **Layout only** |
| "Customize your experience" goals list | **Layout only** |

These four are one multi-step "health survey" screen with a 4-segment progress bar.

### design 6.jpg: HealthPocket onboarding (3 slides)

Logo, illustration, 3 page dots, title, text, START button. **Wired as** a local onboarding carousel (three slides about
booking, visit records and reminders that exist; the medication-database and emergency-contacts slides of the design
are replaced by slides about what the platform does today). No network.

### design 7.jpg: My health, Home with activity, Medical categories (3 screens, navy)

| Screen | Status |
|---|---|
| "My health" 2x2 tiles (Medical, Personal, Lifestyle, Activity) + Discover | **Layout only** (health summary hub) |
| Home: Activity rings (blood pressure, heart rate, walking), "Your appointments" next-appointment card, Shared materials | Next-appointment card is **wired** into Home (1.3). Activity rings and shared materials: **layout only** (devices and vitals have no endpoint) |
| Medical: Diagnosed conditions, Allergies, Illness, Medications, Vaccinations, Family history, Surgical history with counts | **Layout only** |

### design 8.jpg: Doctor details with schedule (1 screen, teal)

Hero with specialty chip, name, **price per session**, stats, "Create schedule", date strip, time chips, Book Appointment.
**Wired** as the doctor profile + booking (1.5 and 1.6). Price and stats: no payment or pricing in the API, omitted.

### design 9.jpg: Search specialties, results, filter sheet (3 screens, purple)

| Screen | Status |
|---|---|
| Search: search box, "Most popular majors" list, other specializations | **Wired** as the service-family and profession chooser feeding discovery |
| Results list (name, specialty, rating, 3 prices, "Available today" times) | **Wired** (name, profession, facility). Prices, rating and times in the row are not available per provider: omitted |
| Filter sheet: sort by, subspecialties, reservation type, "Show results (n)" | **Wired**: service family, delivery mode, profession, open now, radius. Sort by rating or price: not built (not in API) |

### design 10.jpg: Discover, search filter, available doctors (3 screens, indigo)

| Screen | Status |
|---|---|
| Discover: search, Top doctors card with today/tomorrow slot chips, categories | **Wired** as the Find screen with provider results and facility results |
| Search filter: query, location, date, Search | **Wired**: location (device location or a chosen city), service, mode. Date: slots are filtered on the provider screen |
| Available doctors with slot chips | **Wired** (provider list; slots on the profile) |

### design 11.jpg: Doctor's profile with tabs (1 screen, monochrome)

About / Reviews / Availability tabs, rating, price, stats, Message, Book now. **Wired** as profile (About = facility and
role, Availability = open slots). **Not built**: Reviews tab, Message button, price, operations count (no reviews, chat
or pricing in the API).

### design 12.jpg: Doctors list and filtering (4 screens, green)

Our Doctors list with count, filter screen with expandable Region and Expertise checklists, applied chips (Filter
results (6)), result list. **Wired** as the discovery list and filter screen (service family, mode, profession; region
is replaced by distance because the API searches around a place, not by region name).

### design 13.jpg: Schedule appointment, calendar (1 screen, dark green and gold)

Month calendar with available days marked, "Select available date", time-slot grid, doctor cards with price,
"Confirm appointment ($)". **Wired** as the date and time step of booking (month calendar marks days that have open
slots, within the 31-day window the API allows). Price: omitted.

### design 14.jpg: Prendre rendez-vous (French, 1 screen, blue)

Month calendar with arrows, time grid, Confirmer. **Wired**, same booking step as design 13. The text is Swahili and
English from l10n, not French.

### design 15.jpg: Book appointment with reason, type, coupon, total (1 screen, blue)

Doctor card, date strip, time chips, **Reason for visit**, **Consultation type (video / audio) with prices**, coupon,
total, Confirm Booking. **Wired**: doctor card, date, time, and for a home-visit slot the equipment disclosure and
address. **Not built**: reason for visit (the API takes none, so free text would only be discarded), video/audio
choice with prices (the slot's mode is the type), coupon and total (no payments).

### design 16.jpg: Appointment details, reschedule or cancel (1 screen, blue)

Date and time bar, doctor row, **Reschedule** and **Cancel appointment**, Preparation required tasks, "earlier
appointment" alert toggle, Patient, Share appointment details. **Wired**: header, provider, Reschedule (slot picker for
the same provider), Cancel (with confirmation; late-cancel notice under 120 minutes), status chip and reason, home-visit
address and equipment, "checked in" state. **Not built**: preparation tasks, earlier-slot alert, share (no endpoint;
sharing appointment details also leaks health information).

### design 17.jpg: Video call (1 screen)

Remote video, self view, name, timer, mic, camera, End call, flip, chat. **Layout only** (no telehealth service).

### design 18.jpg: Lab results, Potassium trend, Medication record (3 screens, grey)

| Screen | Status |
|---|---|
| Lab results list with range bar | **Layout only** |
| Potassium range chart, period chips (1 day, 1 week, ...), Highlights | **Layout only** |
| Medication record grid by month | **Layout only** |

### design 19.jpg: Prescriptions list, offers, notifications (3 screens, blue)

| Screen | Status |
|---|---|
| Prescriptions list with New / Offers chips and "Send to pharmacies" | **Layout only** (no prescriptions or pharmacy in the API) |
| Prescription with 4-step progress and drug list | **Layout only** |
| Notifications list (New / Older) | The notification list is **wired** (inbox, see 1.x). Pharmacy-offer wording is not used: the real entries are appointment events |

### design 20.jpg: Video call and chat (2 screens, light blue)

Call screen with controls, chat thread with voice message and composer. **Layout only** (no chat service).

### design 21.jpg: Home with recommended doctors, Create prescription (2 screens, blue)

| Screen | Status |
|---|---|
| Home with recommended doctor, categories, top doctors | Merged into Home and Find (**wired** where data exists) |
| Create prescription (name, dose stepper, time of day, before/after food, note, "Another medicine", Create) | **Layout only** (prescriptions are not in the API; shown in the provider area as a disabled form) |

### design 22.jpg: E-prescription (1 screen, navy)

Active chip, medication card, details, Pick up / Delivery. **Layout only**.

### design 23.jpg: Prescription details, refill reminder, help (3 screens, dark green)

**Layout only** (prescriptions, refills, live support are not in the API).

### design 24.jpg: Health status and report analysis (1 screen, teal)

Overall status card, tabs Clinical analytics / Comparisons, report cards with value, range bar and Normal/Abnormal chip.
**Layout only** (labs are not in the API).

### design 25.jpg: Prescription with QR code (1 screen, Czech)

QR, expiry chip, "mark as collected", detail rows. **Layout only**, text in Swahili/English.

### design 26.jpg: Axel Health mobile check-in (4 screens, green)

| Screen | Status |
|---|---|
| Welcome to mobile check-in, "Start identification" | **Not built**: no identity-check flow exists |
| Today's program, "I've arrived" | Today's appointments are **wired** (Appointments tab). "I've arrived" is **not** a patient action: the API allows check-in only by facility staff or the assigned professional (`POST /appointments/{id}/check-in`, never the patient). The patient screen explains this |
| Checked in with queue number | **Wired** as the "Checked in" state on the appointment details; the queue number is **layout only** (no queue) |
| "Now it's your turn", room | **Layout only** |

Staff and professionals check patients in from the **Check-in** list in the provider area (wired).

## Screens the backend supports that no design shows

Mirrored with the same components so the whole flow exists:

- Patient registration (`POST /patients/me`), dependants (`/patients/me/dependants`), consents (`/patients/me/consents`).
- Professional registration: registry lookup then submission, status, resubmission.
- Facility registration and "my facilities".
- Provider area: assigned appointments with Accept / Decline / Ask patient to reschedule, check-in list for facility
  staff, my consultations, start consultation, signed clinical records with amendments, completing a consultation,
  nursing procedure catalogue and recording a procedure.
- Home-visit disclosure (equipment arrangement acknowledgement and visit address) in booking and reschedule.
- Emergency guidance (public).

## Screens added from the UI specification (docs/04, sections 4.1, 8, 10, 11)

| Screen | Status |
|---|---|
| Patient ID (shown once after registering; copy button; "not a password" notice) | **Wired**: shows the ID returned by `POST /patients/me`; no extra request |
| Health status and trend (designs 18, 24), Activity (design 7), Prescription details (designs 22, 23), Check-in (design 26) | **Layout only**, listed under More |
| Pharmacy search with the pharmacist review states (spec 8), Follow-up (spec 11), Before your session (spec 10), Emergency contact and Privacy centre (spec 4.1) | **Layout only**: no pharmacy, follow-up, video or privacy-request endpoints exist |

All of them sit inside the "not available yet" wrapper, hold no data and make no request (`test/features/preview_test.dart`).

## Not built on purpose (backend exists, outside the listed flows)

Availability publishing, facility licences, branches, hours and affiliations, and every `/admin` and `/audit` route
(staff web portals, not the mobile app).

## Needs a decision

- The identity provider's `afya-mobile` client exists in the realm file with the redirect URI left as a placeholder
  (`${MOBILE_REDIRECT_URI}`). The app uses the redirect `tz.healthcare.afyahub:/oauth2redirect` by default; the realm
  must allow exactly that value.
- The privacy notice version in force is not exposed by the API. It is configuration (`PRIVACY_NOTICE_VERSION`) and must
  equal the server's value or registration is rejected (`422`).
- Swahili wording was written by an AI assistant and needs a native-speaker and clinical-governance review before release.

## Where each screen is in the code

All paths are under `lib/features/`. "Wired" screens call the API through a repository in the feature's `data/` folder.

| Screen | File | Backend |
|---|---|---|
| Welcome, onboarding, sign-in, role chooser | `common/authentication/presentation/` | Keycloak (PKCE) |
| Patient registration | `common/registration/presentation/patient_registration_screen.dart` | `POST /patients/me` |
| Professional application and status | `common/registration/presentation/professional_*_screen.dart` | `/registry/lookups`, `/professionals/me` |
| Facility registration, my facilities | `common/registration/presentation/facility_registration_screen.dart`, `my_facilities_screen.dart` | `/facilities` |
| Facility check-in (staff) | `provider/appointments/presentation/facility_checkin_screen.dart` | `/facilities/{id}/appointments`, `/appointments/{id}/check-in` |
| Home | `patient/home/presentation/home_screen.dart` | appointments, notifications |
| Find (providers, facilities), facility, provider profile | `patient/provider_discovery/presentation/` | `/discovery/*` |
| Booking, booked, reschedule, my appointments, details | `patient/appointments/presentation/` | `/appointments*` |
| Notifications | `common/notifications/presentation/notifications_screen.dart` | `/notifications*` |
| Profile, dependants, consents | `common/profile/presentation/` | `/patients/me*` |
| Emergency | `common/emergency/presentation/emergency_screen.dart` | `/public/emergency-guidance` (no token) |
| Visit history and detail | `patient/consultations/presentation/` | `/patients/me/encounters`, `/encounters/{id}*` |
| Nursing catalogue and procedure | `patient/nursing_services/presentation/` | `/nursing/procedures*` |
| Provider consultation, record procedure | `provider/consultations/presentation/` | `/encounters/{id}/records`, `/completion`, `/nursing-procedures` |
| More (list) and every layout-only screen | `patient/more/presentation/` | none |

## How this was checked

- `flutter analyze`: no issues.
- `flutter test`: unit tests for the API client (headers, `Idempotency-Key`, 401 refresh, 429 `Retry-After`, problem
  mapping, wrong shapes), the session manager, validators, EAT time and the models; widget tests for the main screens
  with their error and empty states, booking and clinical writes (request bodies and headers), the gate after sign-in,
  and every layout-only screen (inert, banner shown, no request made, Swahili and English).
- Mock data: `lib/dev/mock_backend.dart` is an in-memory stand-in for the backend (invented people, appointments, notifications,
  dependants, consents, consultations and a nursing procedure). Start it with `flutter run --dart-define=USE_MOCK_DATA=true`
  (add `--dart-define=MOCK_ROLE=professional` or `both` for the provider area, `MOCK_ROLE=new` for the role chooser and registration forms, `--dart-define=MOCK_SIGNED_OUT=true` to start
  at Welcome). Bookings, cancellations, rescheduling, read notifications, dependants, consents, accepting a request,
  check-in and a recorded consultation change the data until the app restarts. It is off unless asked for and a release build
  ignores the flag (the code is compiled out). No request leaves the device and nothing is stored. `tool/ui_preview/main.dart` starts the same mock.
- Emulator check (Android API 37, debug build of `tool/ui_preview/main.dart`, Swahili, canned data): home, my
  appointments, find (place chooser, provider results), provider profile, booking with a chosen time, notifications,
  profile, More and a layout-only screen were opened and compared with designs 15 and 21. Structure matches (date strip,
  time chips, who-is-it-for, confirm summary, quick-action grid, upcoming card). Deliberate differences: no photos,
  ratings, prices, coupons or video/audio types, and the font is Roboto. After the restyle to design one, the emulator showed home,
  find, provider profile, the three booking steps and my appointments matching design one's layout and colours. The checks
  found two real defects, both fixed and covered by tests: day chips overflowing with long Swahili weekday names, and the
  profile screen rendering blank because of an unbounded unread badge in a list tile.
- Second restyle pass (shared state views, detail screens, notifications, dependants, consents, registration forms, More,
  emergency, nursing, facility detail, provider area, a theme for dialogs, sheets, snack bars and form controls). Checked on
  the emulator (English, canned data): notifications, appointment details, home, More, nursing catalogue, visit history and
  visit details. The check found one defect, fixed: the decorative circle on the blue header cards was clipped into a stray
  shape. Widget tests cover the shared pieces (`test/shared/design_widgets_test.dart`).
- Not checked on the emulator after the restyle: welcome, sign-in (widget tests only, at 360x640 and 1.6x text), reschedule,
  dependants, consents, the role chooser, registration forms, emergency, facility detail and the provider area.
  Checked on an Android emulator against a local Keycloak and the real backend (2026-12-23): sign-in through the system
  browser and back (AppAuth, secure storage), patient registration, Patient ID, Home, Profile, consents, dependants, records,
  appointments and notifications. Not checked: an iOS build, a physical device, English on the emulator, the provider area on the emulator (covered by widget tests only), and
  detail screens that need a deeper tap path (appointment details, visit history, nursing, registration).

## Wired after the API gained payments and prescriptions

| Screen | Endpoints | Notes |
|---|---|---|
| Prescriptions list and detail (patient; designs 19, 22 colours) | `GET /patients/me/prescriptions`, `GET /prescriptions/{id}`, `GET /encounters/{id}/prescriptions` | Plain text only, never cached on disk; unknown route/status values show a safe fallback |
| Prescribe (doctor, dentist; design 21 layout) | `POST /encounters/{id}/prescriptions` (`Idempotency-Key`) | No patient or prescriber ids sent; controlled-medicine attestation required; limits checked in the app and again by the server |
| Cancel prescription (prescriber) | `POST /prescriptions/{id}/cancellation` | Only `ENTERED_IN_ERROR`, `CLINICAL_CHANGE`, `PATIENT_REQUEST`; `REPLACED` is the server's alone |
| Price breakdown and Pay now (patient) | `POST /payments/intents` (`Idempotency-Key`, body is only `appointmentId`), `GET /payments/{id}` | Shown for `AWAITING_PAYMENT`; status is polled because it changes only on the provider's verified callback; the API returns no checkout link, so none is invented |
| Record arrival (professional, confirmed home visit) | `POST /appointments/{id}/arrival` | No location is taken |
| Dependant name and date of birth (profile) | `GET /patients/me/dependants/{id}/identity` | Read only on request (the server audits it), held in the dialog only |

## Facility management (Profile > My facilities, and Profile > Work at a facility)

| Screen | Endpoints | Notes |
|---|---|---|
| Facility detail (details, hours, licences) | `GET /facilities/{id}` | Owners and administrators also see Edit and Add a licence; the server answers 404 to anyone else |
| Edit facility (trading name, opening hours) | `PATCH /facilities/{id}/profile` | Only what changed is sent |
| Add a licence | `POST /facilities/{id}/licences` | Counts only after an officer verifies it |
| Services offered | `GET`/`PUT /facilities/{id}/services` | Shown as the facility's own claim; the whole list is replaced |
| Branches | `GET`/`POST /facilities/{id}/branches`, `POST …/branches/{id}/closure` | Closed, never deleted |
| Staff requests (administrators) | `GET /facilities/{id}/affiliations`, `POST …/decision` | The server names no person in a request, so only role, department, arrangement and dates are shown |
| Change history (administrators) | `GET /facilities/{id}/changes` | Who changed it is an id and is not shown |
| Work at a facility (professional) | `GET /facilities/search`, `POST /facilities/{id}/affiliations` | Public summary only; slots can be published only where the request was approved |

## Earnings and payouts (provider area, Tools tab)

Built against backend Phase 5 slice C (PR #25, not merged when written). Threat model: [PAYOUTS_MOBILE_THREAT_MODEL.md](PAYOUTS_MOBILE_THREAT_MODEL.md).

| Screen | Endpoints | Notes |
|---|---|---|
| Earnings (balance, payout number, history) | `GET /payouts/balance`, `GET /payouts/account`, `GET /payouts` | Figures drawn exactly as sent; only the masked number is ever shown; nothing is stored on the phone |
| Set payout number | `PUT /payouts/account`, `DELETE /payouts/account/pending` | Shape checked on the phone, shown back for confirmation, sent once, cleared; active only after the server's waiting time; a waiting change is shown with a Cancel button |
| Ask for a payout | `POST /payouts` (`Idempotency-Key`, body is only `amount`), `POST /payouts/{id}/cancel` | Whole shillings; limits come from the server; confirmation before sending; one key per amount; form hidden while a payout is open |


## Follow-up after a visit (backend Phase 7 slice A, PR #27)

Threat model: [FOLLOWUP_PHARMACY_MOBILE_THREAT_MODEL.md](FOLLOWUP_PHARMACY_MOBILE_THREAT_MODEL.md).

| Screen | Endpoints | Notes |
|---|---|---|
| Follow-ups (patient, More menu) | `GET /patients/me/follow-ups`, `GET /follow-ups/{id}`, `POST /follow-ups/{id}/responses` | Answered once after a confirmation; the emergency warning is drawn whenever the server asks for it; no thresholds |
| Follow-up plan (from a consultation) | `GET`/`POST /encounters/{id}/care-episode`, `POST /care-episodes/{id}/follow-ups` (`Idempotency-Key`), `POST /care-episodes/{id}/closure` | Due after 1, 3, 7, 14, 30 or 90 days; up to 10 questions |
| Patient follow-ups (provider Tools) | `GET /professionals/me/follow-ups`, `POST /follow-ups/{id}/review`, `POST /follow-ups/{id}/cancellation` | Opens on the answers that need review |

## Pharmacy (backend Phase 6 slice A)

| Screen | Endpoints | Notes |
|---|---|---|
| Send to a pharmacy (from a prescription) | `GET /discovery/facilities?service=PHARMACY` or `GET /facilities/search?type=PHARMACY`, `POST /pharmacy-shares` | Says what the pharmacy will see before sending |
| Pharmacy prescriptions (patient, More menu) | `GET /patients/me/pharmacy-shares`, `POST /pharmacy-shares/{id}/revocation` | What was handed over, by line number |
| Pharmacy counter (pharmacist, Tools) | `GET /pharmacies/mine`, `GET /pharmacies/{facilityId}/prescription-shares` | Patient ID only |
| Dispense | `GET /pharmacy-shares/{id}`, `POST /pharmacy-shares/{id}/dispensings` (`Idempotency-Key`), `POST /pharmacy-shares/{id}/rejection` | No medicine name is typed or sent; review tick required |

| Find a medicine (patient, More menu) | `GET /medicines`, `GET /medicines/{id}/availability` | Backend Phase 6 slice B. The text typed is not stored or learned; no quantity shown; asks to confirm before travelling |

Stock is kept by a pharmacy's members through the API (the facility web portal's job; no phone screen).

## Pharmacy orders (backend Phase 6 slice C)

Server threat model: [PHASE6C_THREAT_MODEL.md](../../docs/security/PHASE6C_THREAT_MODEL.md). On the phone: the address, number,
collection code and order contents are never stored or logged; they live only while their screen is open.

| Screen | Endpoints | Notes |
|---|---|---|
| Order medicine (from a pharmacy that has it) | `POST /pharmacy-orders` (`Idempotency-Key`), `GET /patients/me/pharmacy-shares` | One medicine per order; a prescription medicine needs an open share at that pharmacy; pick-up or delivery |
| My medicine orders (patient, More menu) | `GET /patients/me/pharmacy-orders` | Status and total |
| Order (patient) | `GET /patients/me/pharmacy-orders/{id}`, `POST /pharmacy-orders/{id}/confirmation`, `/cancellation` | Shows the collection code once confirmed; both actions ask first |
| Pharmacy orders (pharmacist, Tools) | `GET /pharmacies/mine`, `GET /pharmacies/{facilityId}/orders` | Patient ID only |
| Order (pharmacist) | `GET /pharmacy-orders/{id}/review`, `POST .../decision`, `/ready`, `/handover` | Quantities for the server's lines only; handover needs the patient's 6 digits |

Not built: several medicines in one order (the API allows up to 10), online payment, notifications, and hiding the screen from
screenshots while the collection code is shown.

## Laboratory and radiology (backend Phase 7 slices B and C)

Server threat models: [PHASE7B_THREAT_MODEL.md](../../docs/security/PHASE7B_THREAT_MODEL.md),
[PHASE7C_THREAT_MODEL.md](../../docs/security/PHASE7C_THREAT_MODEL.md). On the phone: results and reports are never stored or
logged, entry fields do not feed the keyboard's learning, and patients are shown to staff as Patient IDs. The server decides
who may see or do what; the phone only hides buttons that would be refused.

| Screen | Endpoints | Notes |
|---|---|---|
| Lab tests / Imaging (patient, More menu) | `GET /patients/me/lab-orders`, `GET /patients/me/imaging-orders` | A result not yet released reads as not ready |
| Tests and imaging (doctor or dentist, from a consultation) | `GET /encounters/{id}/lab-orders`, `/imaging-orders`, cancellation and acknowledgement routes | Acknowledging a critical result asks first |
| Request lab tests / imaging | `GET /facilities/search`, `GET /laboratories/{id}/tests`, `GET /radiology-centres/{id}/examinations`, `POST /encounters/{id}/...` | Up to 10 tests, or one examination |
| Laboratory work (laboratory staff, Tools) | `GET /laboratories/mine`, `GET /laboratories/{id}/orders`, specimen, result and authorisation routes | Only a practitioner sees Authorise; "critical" is always an explicit choice |
| Radiology work (radiographer or doctor, Tools) | `GET /radiology-centres/mine`, `GET /radiology-centres/{id}/orders`, schedule, performance and report routes | A radiographer performs, a doctor reports; times are East Africa Time |

Result notifications (slice D, [PHASE7D_THREAT_MODEL.md](../../docs/security/PHASE7D_THREAT_MODEL.md)): inbox entries carry a
kind and a referral id only. A "ready" entry opens the patient's results; a critical one opens **Critical results** (doctor or
dentist, also in Tools, `GET /professionals/me/critical-lab-results` and `/critical-imaging-reports`), and an escalation opens the
staff work queue.

Not built: keeping the test and examination price lists (facility web portal), SMS or push for critical results, and blocking
screenshots on result screens.
