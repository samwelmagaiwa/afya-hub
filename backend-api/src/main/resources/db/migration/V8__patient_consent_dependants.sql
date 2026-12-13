-- Consent records and dependants (HCP-CLIN-002 section 14; HCP-ARCH-003 section 8 consent_records).

-- ---- consent: purpose-specific, versioned, time-stamped, kept as an append-only series of events. The current
-- state of a purpose is its latest event; withdrawing adds an event and erases nothing.
CREATE TABLE patients.consent_records (
    id             uuid PRIMARY KEY,
    patient_id     uuid        NOT NULL REFERENCES patients.patient_profiles (id),
    purpose        varchar(24) NOT NULL CHECK (purpose IN ('NOTIFICATIONS', 'SERVICE_IMPROVEMENT')),
    notice_version varchar(32) NOT NULL,
    lawful_basis   varchar(8)  NOT NULL CHECK (lawful_basis IN ('CONSENT')),
    status         varchar(9)  NOT NULL CHECK (status IN ('GRANTED', 'WITHDRAWN')),
    captured_at    timestamptz NOT NULL
);

CREATE INDEX consent_records_patient_idx ON patients.consent_records (patient_id, purpose, captured_at DESC);

-- ---- dependants: a separate Patient ID for each, identity encrypted like the patient's own. Authority is only
-- declared until evidence can be checked (no document storage yet), so the only scope is BOOKING and the
-- declaration expires.
CREATE TABLE patients.dependants (
    id                  uuid PRIMARY KEY,
    guardian_patient_id uuid        NOT NULL REFERENCES patients.patient_profiles (id),
    patient_public_id   varchar(20) NOT NULL UNIQUE,
    legal_name_enc      text        NOT NULL,
    date_of_birth_enc   text        NOT NULL,
    relationship        varchar(5)  NOT NULL CHECK (relationship IN ('CHILD', 'WARD')),
    authority_status    varchar(9)  NOT NULL DEFAULT 'DECLARED' CHECK (authority_status IN ('DECLARED', 'VERIFIED')),
    access_scope        varchar(10) NOT NULL DEFAULT 'BOOKING' CHECK (access_scope IN ('BOOKING')),
    valid_until         date        NOT NULL,
    status              varchar(7)  NOT NULL DEFAULT 'ACTIVE' CHECK (status IN ('ACTIVE', 'REMOVED')),
    created_at          timestamptz NOT NULL DEFAULT now(),
    removed_at          timestamptz
);

CREATE INDEX dependants_guardian_idx ON patients.dependants (guardian_patient_id, status);

CREATE FUNCTION patients.refuse_change() RETURNS trigger
    LANGUAGE plpgsql AS $$
BEGIN
    RAISE EXCEPTION 'consent_records is append-only' USING ERRCODE = 'insufficient_privilege';
END $$;

CREATE TRIGGER consent_records_no_change
    BEFORE UPDATE OR DELETE ON patients.consent_records
    FOR EACH ROW EXECUTE FUNCTION patients.refuse_change();

DO $$
BEGIN
    IF EXISTS (SELECT 1 FROM pg_roles WHERE rolname = 'afya_m_patients') THEN
        REVOKE UPDATE, DELETE, TRUNCATE ON patients.consent_records FROM afya_m_patients;
    END IF;
END $$;
