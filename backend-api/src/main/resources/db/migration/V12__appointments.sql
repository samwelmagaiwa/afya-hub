-- Provider availability and appointments (Phase 3; docs/security/PHASE3_APPOINTMENTS_THREAT_MODEL.md).
-- The rules that must never be broken are enforced here, not only in the application (HCP-ARCH-003 section 31.6,
-- PRD section 13): no professional in two places at once, one live booking per slot, no person holding two
-- overlapping appointments. The module holds no name, phone, date of birth or free text about a visit.

-- trusted extension (PostgreSQL 13 and later): needed for equality plus range overlap in one exclusion constraint
CREATE EXTENSION IF NOT EXISTS btree_gist;

CREATE TABLE appointments.slots (
    id              uuid        PRIMARY KEY,
    professional_id uuid        NOT NULL,
    facility_id     uuid        NOT NULL,
    family          varchar(16) NOT NULL,
    mode            varchar(16) NOT NULL,
    starts_at       timestamptz NOT NULL,
    ends_at         timestamptz NOT NULL,
    status          varchar(10) NOT NULL DEFAULT 'OPEN',
    created_at      timestamptz NOT NULL,
    CONSTRAINT slots_family_ck CHECK (family IN ('CONSULTATION', 'NURSING', 'PHYSIOTHERAPY', 'PHARMACY', 'LABORATORY', 'RADIOLOGY')),
    CONSTRAINT slots_mode_ck CHECK (mode IN ('FACILITY', 'HOME_VISIT', 'TELE_CONSULT')),
    CONSTRAINT slots_status_ck CHECK (status IN ('OPEN', 'WITHDRAWN')),
    CONSTRAINT slots_window_ck CHECK (ends_at > starts_at
        AND ends_at - starts_at BETWEEN interval '10 minutes' AND interval '120 minutes'),
    -- One professional, one place at a time, across every facility they work at.
    CONSTRAINT slots_professional_no_overlap EXCLUDE USING gist
        (professional_id WITH =, tstzrange(starts_at, ends_at) WITH &&) WHERE (status = 'OPEN')
);

CREATE INDEX slots_open_by_professional ON appointments.slots (professional_id, starts_at) WHERE status = 'OPEN';

CREATE TABLE appointments.appointments (
    id                   uuid        PRIMARY KEY,
    slot_id              uuid        NOT NULL REFERENCES appointments.slots (id),
    patient_id           uuid        NOT NULL,   -- who booked (the guardian, for a dependant)
    subject_id           uuid        NOT NULL,   -- who the appointment is for: the patient id or a dependant id
    subject_public_id    varchar(32) NOT NULL,   -- the public reference a provider sees; never a name
    subject_relationship varchar(24),            -- null when the patient booked for themself
    professional_id      uuid        NOT NULL,
    facility_id          uuid        NOT NULL,
    provider_name        varchar(160) NOT NULL,  -- public facts copied at booking so lists need no other module
    facility_name        varchar(160) NOT NULL,
    facility_address     varchar(240) NOT NULL,
    family               varchar(16) NOT NULL,
    mode                 varchar(16) NOT NULL,
    starts_at            timestamptz NOT NULL,
    ends_at              timestamptz NOT NULL,
    status               varchar(20) NOT NULL,
    status_reason        varchar(24),
    created_at           timestamptz NOT NULL,
    updated_at           timestamptz NOT NULL,
    CONSTRAINT appointments_status_ck CHECK (status IN
        ('PENDING_PROVIDER', 'CONFIRMED', 'COMPLETED', 'NO_SHOW', 'CANCELLED', 'EXPIRED')),
    CONSTRAINT appointments_reason_ck CHECK (status_reason IS NULL OR status_reason IN
        ('PATIENT_REQUEST', 'PROVIDER_REQUEST', 'PROVIDER_DECLINED', 'NO_RESPONSE')),
    CONSTRAINT appointments_window_ck CHECK (ends_at > starts_at),
    -- Nobody holds two overlapping requests or bookings.
    CONSTRAINT appointments_subject_no_overlap EXCLUDE USING gist
        (subject_id WITH =, tstzrange(starts_at, ends_at) WITH &&) WHERE (status IN ('PENDING_PROVIDER', 'CONFIRMED'))
);

-- One live booking per slot: the backstop behind the row lock taken when booking.
CREATE UNIQUE INDEX appointments_one_live_per_slot ON appointments.appointments (slot_id)
    WHERE status NOT IN ('CANCELLED', 'EXPIRED');

CREATE INDEX appointments_by_patient ON appointments.appointments (patient_id, starts_at DESC);
CREATE INDEX appointments_by_professional ON appointments.appointments (professional_id, starts_at DESC);
CREATE INDEX appointments_pending ON appointments.appointments (created_at) WHERE status = 'PENDING_PROVIDER';

-- Append-only: who moved an appointment to which state, and when (PRD: status history for appointments).
CREATE TABLE appointments.appointment_status_history (
    id             bigserial   PRIMARY KEY,
    appointment_id uuid        NOT NULL REFERENCES appointments.appointments (id),
    from_status    varchar(20),
    to_status      varchar(20) NOT NULL,
    actor_kind     varchar(10) NOT NULL CHECK (actor_kind IN ('PATIENT', 'PROVIDER', 'SYSTEM')),
    actor_user_id  uuid,
    reason         varchar(24),
    at             timestamptz NOT NULL
);

CREATE INDEX appointment_status_history_idx ON appointments.appointment_status_history (appointment_id, id);

CREATE FUNCTION appointments.refuse_change() RETURNS trigger
    LANGUAGE plpgsql AS $$
BEGIN
    RAISE EXCEPTION 'appointment_status_history is append-only' USING ERRCODE = 'insufficient_privilege';
END $$;

CREATE TRIGGER appointment_status_history_no_change
    BEFORE UPDATE OR DELETE ON appointments.appointment_status_history
    FOR EACH ROW EXECUTE FUNCTION appointments.refuse_change();

DO $$
BEGIN
    IF EXISTS (SELECT 1 FROM pg_roles WHERE rolname = 'afya_m_appointments') THEN
        REVOKE UPDATE, DELETE, TRUNCATE ON appointments.appointment_status_history FROM afya_m_appointments;
    END IF;
END $$;

CREATE TABLE appointments.idempotency_keys (
    user_id      uuid        NOT NULL,
    idem_key     varchar(64) NOT NULL,
    request_hash char(64)    NOT NULL,
    resource_id  uuid        NOT NULL,
    created_at   timestamptz NOT NULL,
    PRIMARY KEY (user_id, idem_key)
);
