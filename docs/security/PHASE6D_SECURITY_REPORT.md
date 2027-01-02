# Phase 6, slice D: security report (telehealth video visits)

Threat model: [PHASE6D_THREAT_MODEL.md](PHASE6D_THREAT_MODEL.md) and
[ADR-007](../architecture/ADR-007-telehealth-vendor-and-token-lifecycle.md), both written before the code. Labels follow the
project's security policy: **verified** (a test ran and passed), **implemented, not tested**, **not implemented**, **blocked**.

**Not ready for real patients. No call has been made against Agora yet.** See "Not yet shown" and "Before real patients".

## What was built

Backend: the `telehealth` module (migration `V32`), eight routes under `/api/v1/telehealth/sessions`, a waiting room,
admission and removal, join tokens behind a `VideoProvider` port, ending with an outcome, ejection orders with retry, a job
that ends sessions which no longer qualify, token signing with Agora's builder, and the Agora ejection adapter. Mobile: the
visit screen for both sides, reached from a confirmed video appointment (or a completed one while its visit may still be
open), in Swahili and English, and the video call on
Agora's SDK behind a `VideoEngine` interface.

**New dependencies** (approved by the owner): `io.agora:authentication` 2.1.3 ("AGORA SDK License"; with it `commons-codec`
at the version Spring Boot manages, not the 1.11 it names), `agora_rtc_engine` 6.6.4 (MIT; it pulls Agora's closed-source
native libraries, 4.6.4, at build time) and `permission_handler` 12.0.1 (13.x compiles against Android 37, which the build
could not resolve).

**Build settings changed for the SDK:** the root Gradle file tells the video plugin to compile against Android 36, and the
app leaves out the SDK's screen-sharing module.

**New rights:** `TELECONSULT_JOIN_OWN` (patient), `TELECONSULT_CONDUCT` (doctors, dentists, physiotherapists).

**New settings:** `MODULE_DB_PASSWORD_TELEHEALTH` (required: the application does not start without it), `TELEHEALTH_ENABLED`
(default `false`), `TELEHEALTH_ALLOW_WITHOUT_EJECTION`, `AGORA_APP_ID`, `AGORA_APP_CERTIFICATE`, `AGORA_CUSTOMER_ID`,
`AGORA_CUSTOMER_SECRET`. No credential is in the repository or in the app.

## Not yet shown

Tokens are signed and the app's calls into the SDK are checked against a stand-in. No token has been presented to Agora and
no audio or video has flowed: that needs a real project and two devices.

## Controls and their evidence

| Control | State | Test |
|---|---|---|
| Only the booker and the assigned, verified clinician; everyone else `404` on every route | verified | `TelehealthSecurityIT` |
| Patient has no clinician rights (admit, remove, end) | verified | `TelehealthSecurityIT` |
| Only a confirmed video appointment inside its window; an open visit goes on after its record is completed | verified | `TelehealthSecurityIT`, `TelehealthVisitIT` |
| Cancelled appointment, closed window, suspended clinician: no token, session ended | verified | `TelehealthSecurityIT` |
| Guardian authority rechecked for a dependant | verified | `TelehealthSecurityIT` |
| No patient token before admission or after removal | verified | `TelehealthVisitIT` |
| Limits accepted and location declared before waiting | verified | `TelehealthVisitIT`, `video_visit_test.dart` |
| Removal bans the old number and issues a new one; ending closes the channel | verified against a fake provider | `TelehealthVisitIT` |
| Ejection retried, then recorded as expired | verified | `TelehealthVisitIT` |
| Ejection request format, credential not echoed on failure | verified against a local stand-in | `AgoraChannelControlTest` |
| Completion needs the identity attestation | verified | `TelehealthVisitIT`, `video_visit_test.dart` |
| Unknown fields and free text refused; reports bounded | verified | `TelehealthVisitIT` |
| Event history cannot be changed, including by the module's database role | verified | `TelehealthVisitIT`, `DatabaseRoleIsolationTest` |
| Media key random per session, encrypted at rest, erased at the end; nothing secret in audit | verified | `TelehealthVisitIT` |
| Off by default; start-up fails when half configured; token lifetime capped at 15 minutes | verified | `VideoProviderConfigurationTest` |
| App leaves the call when the server says so or a renewal is refused | verified against a fake engine | `video_visit_test.dart` |
| A renewal that fails for a moment is tried again; a lasting failure ends the call and says so | verified against a fake engine | `video_visit_test.dart` |
| An out-of-date answer from the server does not drop a participant | verified against a fake engine | `video_visit_test.dart` |
| A re-admitted patient's new number is heard and shown without leaving the call | verified against a fake engine and a stand-in SDK | `video_visit_test.dart`, `agora_video_engine_test.dart` |
| A slow video provider does not delay the other timed jobs | verified | `TelehealthJobTest` |
| The screen stays on during a call | **implemented, not tested on a device** (the request is tested against a stand-in SDK; the Android app builds; iOS not built) | `agora_video_engine_test.dart` |
| Rate limits | implemented, not tested | configuration only |
| Token grants join, audio and video to one number in one channel, expiring, signed with the certificate | verified with Agora's parser | `AgoraTokenSignerTest` |
| App encrypts before joining and does not join if that fails | verified against a stand-in SDK | `agora_video_engine_test.dart` |
| App hears and shows only the other side; SDK log off; no recording call | verified against a stand-in SDK | `agora_video_engine_test.dart` |
| Camera and microphone released on leaving, also during a join | verified against a stand-in SDK | `agora_video_engine_test.dart`, `video_visit_test.dart` |
| That media is in fact encrypted, and the two sides can see each other | **not verified** | needs a live project and two devices |
| Agora removes a banned participant; tokens are bound to channel and number | **not verified** | needs a live project (ADR-007 "Live checks") |

All SQL uses bound parameters. The only outbound address is configuration, `https` only, and redirects are not followed.

## Test runs

| Run (28 December 2026) | Result |
|---|---|
| `./mvnw -o verify` (includes 29 telehealth tests) | 739 tests, all passed, `BUILD SUCCESS` |
| `flutter analyze` | no issues |
| `flutter test` (includes 16 telehealth tests) | 506 tests, all passed |
| `flutter build apk --release` | built, 244 MB with all three CPU types (about 93 MB of native code for arm64) |
| Permissions read from that APK | camera, microphone, internet, coarse location, Wi-Fi and network state, audio settings, Bluetooth; no phone state; no screen-capture service |

An earlier full run found two faults in this change, both fixed: the controller reached into domain classes (architecture
rule), and a switched-off server answered `503` to requests with made-up ids (endpoint hardening test). Another run failed
on two timing-sensitive tests of other modules (`PaymentWebhookIT.forgedCallbacksAreRefused` signs exactly at the
tolerance edge; the slot helpers in `AppointmentTestBase` read the clock twice). The payment test failed again in one later run. Both pass in other runs
and are not changed here.

The APK build on the development machine needed `--android-project-arg=kotlin.incremental=false`: the Kotlin compiler
cannot close its caches when the project and the package cache are on different Windows drives.

The runs in the table are on the branch with `origin/master` a40175a merged in. The telehealth migration is numbered `V32`
because master already held `V31` (result notifications). The permissions were read from the APK built before that merge,
which changed no Android build file or manifest.
Master then gained bf41d6c (an audit fix in laboratory and radiology). After merging it, the laboratory, radiology,
telehealth, architecture and API document tests were run again: 52 passed. The full suites were not repeated.

A search of the change for 32-character hexadecimal strings and filled-in secret variables found none.

**After the review fixes (2 January 2027)**, with `origin/master` 5f5992b merged into the branch:

| Run | Result |
|---|---|
| `./mvnw -o -B verify` (includes 30 telehealth tests) | 749 tests, 1 failed: `ClinicalRecordIT`, in the slot helper that reads the clock twice (noted above, not part of this change); that class passed 11 of 11 when run again |
| `flutter analyze` | no issues |
| `flutter test` (includes 28 telehealth tests) | 520 tests, all passed |
| `flutter build apk --debug` (the branch before the merge) | built |

The same secret search over the fixes found nothing. Keeping the screen on needs no new permission. Not run again: the
release APK and its permission list, and nothing was tried on a device.

**Not run:** secret, dependency and static scanners (gitleaks, trivy, semgrep; none installed here, gitleaks runs in CI),
`./mvnw verify` packaging checks beyond the tests, ZAP, load and penetration tests, any test on a device, any iOS build.

## Before real patients

1. Data processing location, PDPC cross-border assessment, data processing agreement and patient notice naming Agora.
2. Clinical approval of the remote-care notice and emergency wording, in both languages.
3. The live Agora checks in ADR-007.
4. **Rotate the Agora App Certificate**: it was shown in a screenshot. Never put it in a chat, ticket or the repository.
5. Console settings: token authentication on, co-host token authentication on, Cloud Recording off.

## Remaining risks and limits

- Anyone can record their own screen. The platform cannot prevent it.
- The Agora SDK is closed source. What it collects about a device and sends to Agora is not something this review could
  inspect; it belongs in the data processing agreement and the patient notice.
- The SDK adds Wi-Fi state, network state, audio settings and Bluetooth permissions to the Android app, and makes the app
  much larger. Bluetooth headsets are not handled or tested (the app does not ask for the Android 12 permission).
- iOS was not built. The usage descriptions are in place; under CocoaPods (not Swift Package Manager) the `Podfile` also
  needs `PERMISSION_CAMERA=1` and `PERMISSION_MICROPHONE=1`.
- If Agora's REST API is unreachable, a removed participant stays until their token expires (at most 15 minutes), although
  the app leaves on its next poll.
- Professionals on the mobile app are not forced to use a second factor (platform gap, ADR-011).
- No notification of admission (the app polls), no telephone fallback number, no retention period for session metadata.
- No web portal screens: clinicians use the mobile app.

## Not implemented

Recording (deliberately), chat, file or screen sharing, a third participant, telephone fallback, push notifications, web
screens.
