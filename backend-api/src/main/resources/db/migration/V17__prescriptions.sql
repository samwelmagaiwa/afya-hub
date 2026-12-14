-- Phase 4 slice C: prescriptions (threat model: docs/security/PHASE4C_THREAT_MODEL.md).
-- Nothing here refers to another module's tables: encounter, patient, professional and facility are ids copied when the
-- prescription is issued. The items are health information and are stored encrypted.

CREATE TABLE clinical.prescriptions (
    seq               bigserial    NOT NULL UNIQUE,
    id                uuid PRIMARY KEY,
    encounter_id      uuid         NOT NULL,
    patient_id        uuid         NOT NULL,
    subject_id        uuid         NOT NULL,
    subject_public_id varchar(32)  NOT NULL,
    professional_id   uuid         NOT NULL,
    prescriber_name   varchar(160) NOT NULL,
    profession_code   varchar(40)  NOT NULL,
    facility_id       uuid         NOT NULL,
    item_count        smallint     NOT NULL CHECK (item_count BETWEEN 1 AND 10),
    items_enc         text         NOT NULL,
    replaces_id       uuid,
    issued_at         timestamptz  NOT NULL,
    expires_at        timestamptz  NOT NULL,
    CONSTRAINT prescriptions_validity_ck CHECK (expires_at > issued_at AND expires_at <= issued_at + interval '90 days'),
    -- A replacement stays inside one consultation: the pair must exist together.
    CONSTRAINT prescriptions_id_encounter_uk UNIQUE (id, encounter_id),
    CONSTRAINT prescriptions_replaces_fk FOREIGN KEY (replaces_id, encounter_id)
        REFERENCES clinical.prescriptions (id, encounter_id),
    CONSTRAINT prescriptions_not_self_ck CHECK (replaces_id IS NULL OR replaces_id <> id)
);

CREATE INDEX prescriptions_encounter_idx ON clinical.prescriptions (encounter_id, seq);
CREATE INDEX prescriptions_patient_idx ON clinical.prescriptions (patient_id, issued_at DESC);
-- A prescription can be replaced once: two racing replacements cannot both succeed.
CREATE UNIQUE INDEX prescriptions_replaced_once ON clinical.prescriptions (replaces_id) WHERE replaces_id IS NOT NULL;

-- A cancellation is its own fact, one per prescription. Status is derived from it and from the expiry.
CREATE TABLE clinical.prescription_cancellations (
    prescription_id uuid PRIMARY KEY REFERENCES clinical.prescriptions (id),
    professional_id uuid        NOT NULL,
    reason          varchar(20) NOT NULL CHECK (reason IN ('ENTERED_IN_ERROR', 'CLINICAL_CHANGE', 'PATIENT_REQUEST', 'REPLACED')),
    cancelled_at    timestamptz NOT NULL
);

CREATE FUNCTION clinical.refuse_change() RETURNS trigger
    LANGUAGE plpgsql AS $$
BEGIN
    RAISE EXCEPTION '% is append-only', TG_TABLE_NAME USING ERRCODE = 'insufficient_privilege';
END $$;

CREATE TRIGGER prescriptions_no_change
    BEFORE UPDATE OR DELETE ON clinical.prescriptions
    FOR EACH ROW EXECUTE FUNCTION clinical.refuse_change();

CREATE TRIGGER prescription_cancellations_no_change
    BEFORE UPDATE OR DELETE ON clinical.prescription_cancellations
    FOR EACH ROW EXECUTE FUNCTION clinical.refuse_change();

CREATE TABLE clinical.idempotency_keys (
    user_id      uuid        NOT NULL,
    idem_key     varchar(64) NOT NULL,
    request_hash char(64)    NOT NULL,
    resource_id  uuid        NOT NULL,
    created_at   timestamptz NOT NULL,
    PRIMARY KEY (user_id, idem_key)
);

DO $$
BEGIN
    IF EXISTS (SELECT 1 FROM pg_roles WHERE rolname = 'afya_m_clinical') THEN
        REVOKE UPDATE, DELETE, TRUNCATE ON clinical.prescriptions FROM afya_m_clinical;
        REVOKE UPDATE, DELETE, TRUNCATE ON clinical.prescription_cancellations FROM afya_m_clinical;
    END IF;
END $$;
