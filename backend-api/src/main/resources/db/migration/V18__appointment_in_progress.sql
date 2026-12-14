-- Phase 4, slice D: the appointment state IN_PROGRESS (a consultation has started).
-- Threat model: docs/security/PHASE4D_THREAT_MODEL.md (D4 to D6).

ALTER TABLE appointments.appointments DROP CONSTRAINT appointments_status_ck;
ALTER TABLE appointments.appointments ADD CONSTRAINT appointments_status_ck CHECK (status IN
    ('PENDING_PROVIDER', 'CONFIRMED', 'CHECKED_IN', 'IN_PROGRESS', 'RESCHEDULE_REQUESTED', 'COMPLETED', 'NO_SHOW',
     'CANCELLED', 'EXPIRED'));

-- A person still cannot hold two overlapping appointments, whatever stage they are at, in progress included.
ALTER TABLE appointments.appointments DROP CONSTRAINT appointments_subject_no_overlap;
ALTER TABLE appointments.appointments ADD CONSTRAINT appointments_subject_no_overlap EXCLUDE USING gist
    (subject_id WITH =, tstzrange(starts_at, ends_at) WITH &&)
    WHERE (status IN ('PENDING_PROVIDER', 'CONFIRMED', 'CHECKED_IN', 'IN_PROGRESS', 'RESCHEDULE_REQUESTED'));
