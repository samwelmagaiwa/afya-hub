-- Phase 4 slice A: encounters and clinical records (threat model: docs/security/PHASE4A_THREAT_MODEL.md).
-- Nothing here refers to another module's tables: patient, professional, facility and appointment are ids only, copied
-- when the encounter starts. No name, contact or identity document is stored; the patient is a public reference.

CREATE TABLE encounters.encounters (
    id                   uuid PRIMARY KEY,
    appointment_id       uuid        NOT NULL UNIQUE,
    patient_id           uuid        NOT NULL,
    subject_id           uuid        NOT NULL,
    subject_public_id    varchar(32) NOT NULL,
    subject_relationship varchar(24),
    professional_id      uuid        NOT NULL,
    provider_name        varchar(160) NOT NULL,
    facility_id          uuid        NOT NULL,
    family               varchar(24) NOT NULL,
    mode                 varchar(24) NOT NULL,
    status               varchar(12) NOT NULL CHECK (status IN ('IN_PROGRESS', 'COMPLETED')),
    started_at           timestamptz NOT NULL,
    completed_at         timestamptz,
    CONSTRAINT encounters_completed_ck CHECK ((status = 'COMPLETED') = (completed_at IS NOT NULL))
);

CREATE INDEX encounters_professional_idx ON encounters.encounters (professional_id, started_at DESC);
CREATE INDEX encounters_patient_idx ON encounters.encounters (patient_id, started_at DESC);

-- A signed record. It is never changed or removed; a correction is a later record that amends an earlier one of the
-- same encounter (the composite key below makes the database refuse an amendment across encounters).
CREATE TABLE encounters.clinical_records (
    seq                bigserial   NOT NULL UNIQUE,
    id                 uuid PRIMARY KEY,
    encounter_id       uuid        NOT NULL REFERENCES encounters.encounters (id),
    record_type        varchar(16) NOT NULL CHECK (record_type IN ('NOTE', 'ASSESSMENT', 'ADVICE', 'REFERRAL', 'FOLLOW_UP')),
    body_enc           text        NOT NULL,
    author_professional_id uuid    NOT NULL,
    author_name        varchar(160) NOT NULL,
    amends_record_id   uuid,
    created_at         timestamptz NOT NULL,
    signed_at          timestamptz NOT NULL,
    CONSTRAINT clinical_records_encounter_uk UNIQUE (id, encounter_id),
    CONSTRAINT clinical_records_amends_fk FOREIGN KEY (amends_record_id, encounter_id)
        REFERENCES encounters.clinical_records (id, encounter_id),
    CONSTRAINT clinical_records_not_self_ck CHECK (amends_record_id IS NULL OR amends_record_id <> id)
);

CREATE INDEX clinical_records_encounter_idx ON encounters.clinical_records (encounter_id, seq);

CREATE FUNCTION encounters.refuse_change() RETURNS trigger
    LANGUAGE plpgsql AS $$
BEGIN
    RAISE EXCEPTION 'clinical_records is append-only' USING ERRCODE = 'insufficient_privilege';
END $$;

CREATE TRIGGER clinical_records_no_change
    BEFORE UPDATE OR DELETE ON encounters.clinical_records
    FOR EACH ROW EXECUTE FUNCTION encounters.refuse_change();

CREATE TABLE encounters.idempotency_keys (
    user_id      uuid        NOT NULL,
    idem_key     varchar(64) NOT NULL,
    request_hash char(64)    NOT NULL,
    resource_id  uuid        NOT NULL,
    created_at   timestamptz NOT NULL,
    PRIMARY KEY (user_id, idem_key)
);

-- Nothing is deleted in this slice (no retention schedule is approved), and a signed record cannot be changed.
DO $$
BEGIN
    IF EXISTS (SELECT 1 FROM pg_roles WHERE rolname = 'afya_m_encounters') THEN
        REVOKE UPDATE, DELETE, TRUNCATE ON encounters.clinical_records FROM afya_m_encounters;
        REVOKE DELETE, TRUNCATE ON encounters.encounters FROM afya_m_encounters;
    END IF;
END $$;
