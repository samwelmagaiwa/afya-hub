-- Phase 5, slice A: a price on every slot, copied onto the appointment at booking, and the state AWAITING_PAYMENT.
-- Threat model: docs/security/PHASE5A_THREAT_MODEL.md (D1 to D3). Existing rows get a price of zero (free), so nothing
-- that exists today changes.

ALTER TABLE appointments.slots
    ADD COLUMN service_amount     bigint NOT NULL DEFAULT 0,
    ADD COLUMN travel_amount      bigint NOT NULL DEFAULT 0,
    ADD COLUMN consumables_amount bigint NOT NULL DEFAULT 0;
ALTER TABLE appointments.slots ADD CONSTRAINT slots_price_ck CHECK (
    service_amount BETWEEN 0 AND 10000000 AND travel_amount BETWEEN 0 AND 10000000
    AND consumables_amount BETWEEN 0 AND 10000000
    AND service_amount + travel_amount + consumables_amount <= 10000000);
-- Travel and consumables are lines of a home visit only.
ALTER TABLE appointments.slots ADD CONSTRAINT slots_price_mode_ck CHECK (
    mode = 'HOME_VISIT' OR (travel_amount = 0 AND consumables_amount = 0));

ALTER TABLE appointments.appointments
    ADD COLUMN price_service     bigint NOT NULL DEFAULT 0,
    ADD COLUMN price_travel      bigint NOT NULL DEFAULT 0,
    ADD COLUMN price_consumables bigint NOT NULL DEFAULT 0,
    ADD COLUMN payment_due_at    timestamptz;
ALTER TABLE appointments.appointments ADD CONSTRAINT appointments_price_ck CHECK (
    price_service BETWEEN 0 AND 10000000 AND price_travel BETWEEN 0 AND 10000000
    AND price_consumables BETWEEN 0 AND 10000000
    AND price_service + price_travel + price_consumables <= 10000000);
ALTER TABLE appointments.appointments ADD CONSTRAINT appointments_price_mode_ck CHECK (
    mode = 'HOME_VISIT' OR (price_travel = 0 AND price_consumables = 0));
-- Waiting for payment means there is a time limit, and only a priced appointment can wait.
ALTER TABLE appointments.appointments ADD CONSTRAINT appointments_awaiting_ck CHECK (
    status <> 'AWAITING_PAYMENT'
    OR (payment_due_at IS NOT NULL AND price_service + price_travel + price_consumables > 0));

ALTER TABLE appointments.appointments DROP CONSTRAINT appointments_status_ck;
ALTER TABLE appointments.appointments ADD CONSTRAINT appointments_status_ck CHECK (status IN
    ('PENDING_PROVIDER', 'AWAITING_PAYMENT', 'CONFIRMED', 'CHECKED_IN', 'IN_PROGRESS', 'RESCHEDULE_REQUESTED', 'COMPLETED',
     'NO_SHOW', 'CANCELLED', 'EXPIRED'));
ALTER TABLE appointments.appointments DROP CONSTRAINT appointments_reason_ck;
ALTER TABLE appointments.appointments ADD CONSTRAINT appointments_reason_ck CHECK (status_reason IS NULL OR status_reason IN
    ('PATIENT_REQUEST', 'PATIENT_LATE_CANCEL', 'PATIENT_RESCHEDULE', 'PROVIDER_REQUEST', 'PROVIDER_DECLINED', 'NO_RESPONSE',
     'PAYMENT_NOT_MADE'));

-- A person still cannot hold two overlapping appointments, whatever stage they are at, waiting for payment included.
ALTER TABLE appointments.appointments DROP CONSTRAINT appointments_subject_no_overlap;
ALTER TABLE appointments.appointments ADD CONSTRAINT appointments_subject_no_overlap EXCLUDE USING gist
    (subject_id WITH =, tstzrange(starts_at, ends_at) WITH &&)
    WHERE (status IN ('PENDING_PROVIDER', 'AWAITING_PAYMENT', 'CONFIRMED', 'CHECKED_IN', 'IN_PROGRESS', 'RESCHEDULE_REQUESTED'));

CREATE INDEX appointments_awaiting_payment ON appointments.appointments (payment_due_at) WHERE status = 'AWAITING_PAYMENT';
