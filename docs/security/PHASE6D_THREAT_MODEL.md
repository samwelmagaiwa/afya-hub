# Phase 6, slice D: threat model (telehealth video visits)

Written before the code, as HCP-ARCH-003 section 31.2 requires. Sources: HCP-PRD-001 section 14; HCP-CLIN-002 section 10;
HCP-ARCH-003 sections 11 to 13 and 25; HCP-UX-004 section 10. The vendor and token lifecycle decision is
[ADR-007](../architecture/ADR-007-telehealth-vendor-and-token-lifecycle.md). Risk level: **Critical** (live health
information, and a wrong person joining a consultation cannot be undone).

**Not ready for real patients.** Where Agora processes data and the PDPC cross-border assessment are open (section 5).

## 1. Scope

A video session for one confirmed remote appointment; a waiting room; admission and removal by the clinician; short-lived
join tokens; ending the session with an outcome; session metadata. Out: recording, chat, screen or file sharing, group
calls, interpreters or carers as third participants, telephone fallback, push notifications, web portal screens.

## 2. Assets and actors

Assets: the live audio and video; the Agora App Certificate and REST credentials; join tokens; the media encryption key;
who consulted whom, when, and with what outcome.

Actors: the patient who booked (or the guardian of a dependant); the assigned professional; other signed-in users; facility
and platform staff; someone holding a copied token; Agora as processor; a network observer.

Trust boundaries: app to API (authenticated REST); app to Agora (media, outside our servers); API to Agora (REST, ejection
only).

## 3. Decisions (the strictest choice wherever clinical governance has not decided)

- **T1 Off by default.** `TELEHEALTH_ENABLED=false`. When on, start-up fails without the App ID, App Certificate and the
  REST credentials used to eject. Development may waive ejection explicitly (`TELEHEALTH_ALLOW_WITHOUT_EJECTION=true`).
- **T2 Which appointments.** Mode `TELE_CONSULT` and status `CONFIRMED`, `CHECKED_IN` or `IN_PROGRESS` (both later states
  follow from confirmed), from 15 minutes before the start to 30 minutes after the end. Checked again on every call.
  A visit already open goes on when the clinician completes the consultation record during it (the appointment becomes
  `COMPLETED`), so that the call is not cut and its outcome is still recorded. No new visit is opened for a completed
  appointment, and the time window still applies.
- **T3 Who.** Only the patient account on the appointment (for a dependant, only while the guardian's authority is in
  force) and the assigned professional, verified and current, holding `TELECONSULT_CONDUCT`. Everyone else gets `404`.
  Facility and platform staff have no way in. A guardian's recorded scope is "booking"; attending the visit they booked for
  a child is treated as part of it, which the owner should confirm.
- **T4 Waiting room.** The patient first acknowledges the limits of remote care and says they are in Tanzania. The server
  issues the patient no token until the professional admits them. A session id or a link gives nothing by itself.
- **T5 Identity.** Both sides sign in. The clinician confirms the patient's identity in the call; a session cannot be
  ended as completed, or as needing an in-person visit, without that attestation and a patient who was admitted.
- **T6 Tokens.** Built on the server, 10 minutes (never above 15), for one channel and one participant number, with join
  and publish-audio/video rights only. Renewal repeats every check. The channel name is random per session; participant
  numbers are random, never 0.
- **T7 Media encryption.** A random AES-256-GCM key and salt per session, given only with a join token, stored encrypted and
  erased when the session ends, so media relayed by Agora is encrypted with a key Agora is not given.
- **T8 Revocation.** Removing a patient bans their participant number and gives them a new one; ending bans the channel.
  The order is stored in the same transaction as the change and retried until Agora accepts it or the last token has
  expired. A job ends sessions whose appointment stopped qualifying, whose window closed or whose professional is no
  longer current. Orders are sent on a thread of their own, so a slow provider never delays the other timed jobs (critical
  result alerts among them). The app reads the new number and shows it without leaving the call.
- **T9 No recording.** No recording API is called, no recording credential exists, and the app has no record control.
- **T10 Metadata only.** Append-only events: who (user id and side), what, when, a code. No media, token, key, channel,
  name or free text in events, audit or logs.
- **T11 Bounds.** One open session per appointment, at most 5 per appointment; after a session ends only the professional
  opens another. Rate limits on every route. Connection problem reports are a fixed list, at most 20 per session.

## 4. STRIDE and abuse cases

| # | Threat | Impact / likelihood | Control | Test |
|---|---|---|---|---|
| F1 | S: stranger joins by guessing or being sent a session id | Critical / medium | T3, T4 | stranger gets `404` on every route |
| F2 | S: patient skips the waiting room by calling the token route | High / medium | T4 | token refused before admission and after removal |
| F3 | S: wrong person on the patient's phone | High / medium | T5 | completion without attestation refused |
| F4 | E: facility owner, admin or another clinician joins | Critical / medium | T3 | each gets `404` |
| F5 | E: suspended professional, or ended guardian authority | High / low | T2, T3, T8 | refused; job ends the session |
| F6 | S/I: token copied from a device | High / low | T6, T8 | short expiry; bound to channel and number; ban on remove |
| F7 | E: removed patient reuses their old token | High / medium | T8 | ban on the old number; new number afterwards |
| F8 | E: join after the visit ended or the appointment was cancelled | High / medium | T2, T8 | token refused; channel ban; job ends cancelled sessions |
| F9 | I: App Certificate or REST secret leaks through repository, app or logs | Critical / medium | T1, T10 | secret scan; tests assert responses carry neither |
| F10 | I: Agora or a network observer reads the media | Critical / low | T7 | key is per session and never in the database in clear |
| F11 | T: client chooses its own channel, number, role or lifetime | High / medium | T6 | unknown fields rejected; all values server side |
| F12 | R: dispute over whether the consultation happened | Medium / medium | T10 | events recorded; update and delete refused |
| F13 | D: flooding sessions, tokens or ban calls | Medium / medium | T11 | limits configured and tested |
| F14 | D: Agora REST is down when a session ends | High / low | T8 | the order stays pending and is retried; audited |
| F15 | T: two requests race (admit and remove, two opens) | Medium / medium | row lock, unique index | state checked under lock |
| F16 | I: recording is introduced quietly | High / low | T9 | adapter exposes no recording operation |
| F17 | I: the server is made to call another host (SSRF) | High / low | fixed `https` base address from configuration, never from a request | adapter test |

## 5. Privacy and legal (open: blocks real patients)

- Agora relays the media and sees network addresses, device and channel metadata. Where it processes them is not decided.
  A PDPC cross-border transfer assessment, a data processing agreement and a patient notice naming the processor are
  needed first. This platform stores no media.
- The wording of the remote-care limits and emergency guidance needs clinical approval in both languages.
- The location declaration is the patient's own word. Whether care to a patient outside Tanzania is allowed at all is a
  regulatory decision; until then it is refused.

## 6. Accepted limits (for the owner)

- **Agora behaviour is not verified against a live project**: that a ban removes someone already in the channel, how
  quickly, that a token works only for its own participant number, and that expiry removes the holder. Run the live checks
  in ADR-007 before real use.
- A participant can record with another device or a screen recorder. The platform cannot stop this.
- A token taken from a compromised device works until it expires or the holder is removed.
- Professionals sign in on the mobile app at the same level as patients until the platform's mobile MFA decision (ADR-011).
- No notification tells the patient they were admitted: the app asks every few seconds.
- No telephone fallback number, and no retention period for session metadata, is decided.
- A completed consultation record does not end an open visit: until the clinician ends it, or 30 minutes after the
  appointment's end, its two participants can still get a token. The owner should confirm this.
