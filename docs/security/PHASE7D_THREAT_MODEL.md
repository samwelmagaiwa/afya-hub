# Phase 7 slice D: result notifications and critical-result escalation (threat model)

Written before the code. Requirement (PRD, laboratory and radiology): "Critical results require notification to a responsible
clinician, acknowledgement tracking, escalation and closure."

## What is built

- **Notify.** When a result is released: the referring clinician is told (critical, or ready), and the patient is told when
  there is something they may read.
- **Escalate.** A critical result that is still not acknowledged after a set time is raised again: to the clinician, and to the
  person who released it, so that they can telephone.
- **Work list.** The referring clinician can list their critical results that still need acknowledgement.
- **Closure** is the acknowledgement that already exists.

## Threats and controls

| # | Threat | Control |
|---|---|---|
| D1 | Health information reaches an inbox, log or lock screen | An entry carries only a kind and the referral id, as in Phase 3. No name, test, value or facility |
| D2 | The patient learns of a critical result before the clinician does | The patient is told only when nothing on the referral is held. The kind is the same "ready" as for any result, so it does not say a result was critical |
| D3 | A notification goes to the wrong person | The recipient is read from the stored referral (who asked, who released, whose account). Nothing in a request names a recipient |
| D4 | A dependant's result is announced to someone who no longer acts for them | The account holder is told only while the guardianship is in force, the same rule as reading the result |
| D5 | Someone reads another clinician's work list | Only referrals the caller asked for, and only while they are the responsible professional of that consultation; verified profession checked; the read is audited |
| D6 | A notification is lost | The outbox row is written in the same transaction as the result; a relay delivers at least once; the inbox ignores repeats; a row is given up after 10 failures and logged |
| D7 | A critical result is forgotten | Repeated escalation up to a set number of times, each recorded and audited; the result stays on the work list until acknowledged |
| D8 | Two servers escalate the same result twice | One row per result version and level (primary key), under the same lock as acknowledgement |
| D9 | Escalation after the result was acknowledged or replaced | Checked again under the lock; only the latest released version is escalated |
| D10 | Flooding an inbox | Acknowledging twice adds nothing; escalation stops at the set number of levels |
| D11 | Delivered outbox rows build up a second record of who had critical results | Delivered rows are deleted after 30 days |
| D12 | A clinician reads results from the work list and the log does not say whose they were | Each consultation shown is recorded against that consultation, as when its results are opened from the consultation; nothing is returned if it cannot be recorded |
| D13 | An old, overdue critical result drops off the work list because newer ones fill it, so nobody acknowledges it and the patient never reads it | The list returns every outstanding referral of the caller, longest waiting first. It is bounded by what that clinician has not yet acknowledged, and reads are rate limited |

## Residual risks (must be settled before real patients)

- **In-app only.** There is no SMS, push or telephone call. A clinician who does not open the app sees nothing. A written
  telephone procedure is needed at each laboratory and centre.
- **Times are a clinical decision.** The defaults (every 30 minutes, 3 times) are placeholders for a clinical safety owner.
- **Only the referring clinician can acknowledge.** If they are off duty nobody else can close the result in the system. A
  cover or hand-over rule is a clinical and product decision.
- After the last escalation nothing more is sent.
