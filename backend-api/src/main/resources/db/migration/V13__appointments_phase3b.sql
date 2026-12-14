-- Completes Phase 3 (docs/security/PHASE3B_THREAT_MODEL.md): check-in, reschedule, home-visit disclosure and a
-- transactional outbox for notifications. Slots and appointments keep the two user ids they notify; neither is ever
-- returned by an API.

-- ---- slots: who owns the slot, and who supplies what for a home visit ----
ALTER TABLE appointments.slots ADD COLUMN professional_user_id uuid;
ALTER TABLE appointments.slots ADD COLUMN equipment_model varchar(20);

UPDATE appointments.slots s SET professional_user_id = p.user_id
  FROM professionals.professional_profiles p WHERE p.id = s.professional_id;
-- A slot published before this change has no disclosure, so a home-visit one cannot be offered any more.
UPDATE appointments.slots SET status = 'WITHDRAWN', equipment_model = 'PROVIDER_SUPPLIED' WHERE mode = 'HOME_VISIT';
ALTER TABLE appointments.slots ALTER COLUMN professional_user_id SET NOT NULL;

ALTER TABLE appointments.slots ADD CONSTRAINT slots_equipment_ck CHECK (equipment_model IS NULL
    OR equipment_model IN ('PROVIDER_SUPPLIED', 'PATIENT_SUPPLIED', 'FACILITY_SUPPLIED'));
-- Only a home visit states an arrangement, and every home visit does.
ALTER TABLE appointments.slots ADD CONSTRAINT slots_equipment_home_ck CHECK ((mode = 'HOME_VISIT') = (equipment_model IS NOT NULL));

-- ---- appointments ----
ALTER TABLE appointments.appointments ADD COLUMN patient_user_id uuid;
ALTER TABLE appointments.appointments ADD COLUMN provider_user_id uuid;
UPDATE appointments.appointments a SET patient_user_id = p.user_id
  FROM patients.patient_profiles p WHERE p.id = a.patient_id;
UPDATE appointments.appointments a SET provider_user_id = p.user_id
  FROM professionals.professional_profiles p WHERE p.id = a.professional_id;
ALTER TABLE appointments.appointments ALTER COLUMN patient_user_id SET NOT NULL;
ALTER TABLE appointments.appointments ALTER COLUMN provider_user_id SET NOT NULL;

ALTER TABLE appointments.appointments ADD COLUMN equipment_model varchar(20);
ALTER TABLE appointments.appointments ADD COLUMN visit_address_enc text;      -- encrypted; erased when the appointment ends
ALTER TABLE appointments.appointments ADD COLUMN rescheduled_from uuid REFERENCES appointments.appointments (id);
ALTER TABLE appointments.appointments ADD COLUMN reschedule_count smallint NOT NULL DEFAULT 0;
ALTER TABLE appointments.appointments ADD COLUMN reminder_sent_at timestamptz;

ALTER TABLE appointments.appointments ADD CONSTRAINT appointments_equipment_ck CHECK (equipment_model IS NULL
    OR equipment_model IN ('PROVIDER_SUPPLIED', 'PATIENT_SUPPLIED', 'FACILITY_SUPPLIED'));
ALTER TABLE appointments.appointments ADD CONSTRAINT appointments_reschedule_count_ck CHECK (reschedule_count BETWEEN 0 AND 3);
-- An address exists only for a home visit.
ALTER TABLE appointments.appointments ADD CONSTRAINT appointments_address_home_ck
    CHECK (visit_address_enc IS NULL OR mode = 'HOME_VISIT');

-- New states and reasons.
ALTER TABLE appointments.appointments DROP CONSTRAINT appointments_status_ck;
ALTER TABLE appointments.appointments ADD CONSTRAINT appointments_status_ck CHECK (status IN
    ('PENDING_PROVIDER', 'CONFIRMED', 'CHECKED_IN', 'RESCHEDULE_REQUESTED', 'COMPLETED', 'NO_SHOW', 'CANCELLED', 'EXPIRED'));
ALTER TABLE appointments.appointments DROP CONSTRAINT appointments_reason_ck;
ALTER TABLE appointments.appointments ADD CONSTRAINT appointments_reason_ck CHECK (status_reason IS NULL OR status_reason IN
    ('PATIENT_REQUEST', 'PATIENT_LATE_CANCEL', 'PATIENT_RESCHEDULE', 'PROVIDER_REQUEST', 'PROVIDER_DECLINED', 'NO_RESPONSE'));

-- A person still cannot hold two overlapping appointments, whatever stage they are at.
ALTER TABLE appointments.appointments DROP CONSTRAINT appointments_subject_no_overlap;
ALTER TABLE appointments.appointments ADD CONSTRAINT appointments_subject_no_overlap EXCLUDE USING gist
    (subject_id WITH =, tstzrange(starts_at, ends_at) WITH &&)
    WHERE (status IN ('PENDING_PROVIDER', 'CONFIRMED', 'CHECKED_IN', 'RESCHEDULE_REQUESTED'));

CREATE INDEX appointments_by_facility ON appointments.appointments (facility_id, starts_at DESC);
CREATE INDEX appointments_reminders ON appointments.appointments (starts_at)
    WHERE status = 'CONFIRMED' AND reminder_sent_at IS NULL;
CREATE INDEX appointments_reschedule_pending ON appointments.appointments (updated_at)
    WHERE status = 'RESCHEDULE_REQUESTED';

-- ---- transactional outbox (HCP-ARCH-003 section 31.7) ----
-- Written in the same transaction as the change it reports. The kind is checked by the receiver, not here, so a
-- poison row can be seen and parked instead of blocking the change that wrote it.
CREATE TABLE appointments.outbox (
    id                bigserial   PRIMARY KEY,
    recipient_user_id uuid        NOT NULL,
    kind              varchar(40) NOT NULL,
    appointment_id    uuid        NOT NULL,
    created_at        timestamptz NOT NULL,
    status            varchar(8)  NOT NULL DEFAULT 'PENDING' CHECK (status IN ('PENDING', 'SENT', 'DEAD')),
    attempts          smallint    NOT NULL DEFAULT 0,
    sent_at           timestamptz
);
CREATE INDEX outbox_pending ON appointments.outbox (id) WHERE status = 'PENDING';
CREATE INDEX outbox_sent_at ON appointments.outbox (sent_at) WHERE status = 'SENT';

-- The facility's own staff can check a patient in.
ALTER TABLE appointments.appointment_status_history DROP CONSTRAINT appointment_status_history_actor_kind_check;
ALTER TABLE appointments.appointment_status_history ADD CONSTRAINT appointment_status_history_actor_kind_check
    CHECK (actor_kind IN ('PATIENT', 'PROVIDER', 'FACILITY', 'SYSTEM'));
