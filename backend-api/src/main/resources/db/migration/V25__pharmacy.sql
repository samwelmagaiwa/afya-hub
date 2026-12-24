-- Phase 6 slice A: dispensing against a digital prescription (threat model: docs/security/PHASE6A_THREAT_MODEL.md).
-- Nothing here refers to another module's tables: prescription, patient, facility and professional are ids copied when the
-- patient shares. No medicine name is stored here. What was dispensed is health information and is stored encrypted.
-- Every fact (share, closure, dispensing) is its own append-only row; the status of a share is derived, never stored.

CREATE TABLE pharmacy.prescription_shares (
    seq               bigserial    NOT NULL UNIQUE,
    id                uuid PRIMARY KEY,
    prescription_id   uuid         NOT NULL,
    patient_id        uuid         NOT NULL,
    subject_id        uuid         NOT NULL,
    subject_public_id varchar(32)  NOT NULL,
    facility_id       uuid         NOT NULL,
    shared_by_user    uuid         NOT NULL,
    shared_at         timestamptz  NOT NULL,
    expires_at        timestamptz  NOT NULL,
    CONSTRAINT prescription_shares_validity_ck CHECK (expires_at > shared_at AND expires_at <= shared_at + interval '7 days')
);
CREATE INDEX prescription_shares_prescription_idx ON pharmacy.prescription_shares (prescription_id);
CREATE INDEX prescription_shares_facility_idx ON pharmacy.prescription_shares (facility_id, expires_at);
CREATE INDEX prescription_shares_patient_idx ON pharmacy.prescription_shares (patient_id, seq DESC);

CREATE TABLE pharmacy.share_closures (
    share_id   uuid PRIMARY KEY REFERENCES pharmacy.prescription_shares (id),
    outcome    varchar(16) NOT NULL CHECK (outcome IN ('REVOKED', 'REJECTED', 'DISPENSED')),
    reason     varchar(32) CHECK (reason IN ('OUT_OF_STOCK', 'NEEDS_PRESCRIBER_CLARIFICATION', 'SAFETY_CONCERN',
                                             'OTHER')),
    closed_by  uuid        NOT NULL,
    closed_at  timestamptz NOT NULL,
    CONSTRAINT share_closures_reason_ck CHECK ((outcome = 'REJECTED') = (reason IS NOT NULL))
);

CREATE TABLE pharmacy.dispensings (
    seq               bigserial    NOT NULL UNIQUE,
    id                uuid PRIMARY KEY,
    share_id          uuid         NOT NULL REFERENCES pharmacy.prescription_shares (id),
    prescription_id   uuid         NOT NULL,
    facility_id       uuid         NOT NULL,
    professional_id   uuid         NOT NULL,
    pharmacist_name   varchar(160) NOT NULL,
    lines_enc         text         NOT NULL,
    counselled        boolean      NOT NULL,
    dispensed_at      timestamptz  NOT NULL
);
CREATE INDEX dispensings_prescription_idx ON pharmacy.dispensings (prescription_id, seq);
CREATE INDEX dispensings_share_idx ON pharmacy.dispensings (share_id, seq);

CREATE FUNCTION pharmacy.refuse_change() RETURNS trigger
    LANGUAGE plpgsql AS $$
BEGIN
    RAISE EXCEPTION '% is append-only', TG_TABLE_NAME USING ERRCODE = 'insufficient_privilege';
END $$;

CREATE TRIGGER prescription_shares_no_change BEFORE UPDATE OR DELETE ON pharmacy.prescription_shares
    FOR EACH ROW EXECUTE FUNCTION pharmacy.refuse_change();
CREATE TRIGGER share_closures_no_change BEFORE UPDATE OR DELETE ON pharmacy.share_closures
    FOR EACH ROW EXECUTE FUNCTION pharmacy.refuse_change();
CREATE TRIGGER dispensings_no_change BEFORE UPDATE OR DELETE ON pharmacy.dispensings
    FOR EACH ROW EXECUTE FUNCTION pharmacy.refuse_change();

CREATE TABLE pharmacy.idempotency_keys (
    user_id      uuid        NOT NULL,
    idem_key     varchar(64) NOT NULL,
    request_hash char(64)    NOT NULL,
    resource_id  uuid        NOT NULL,
    created_at   timestamptz NOT NULL,
    PRIMARY KEY (user_id, idem_key)
);

DO $$
BEGIN
    IF EXISTS (SELECT 1 FROM pg_roles WHERE rolname = 'afya_m_pharmacy') THEN
        REVOKE UPDATE, DELETE, TRUNCATE ON pharmacy.prescription_shares FROM afya_m_pharmacy;
        REVOKE UPDATE, DELETE, TRUNCATE ON pharmacy.share_closures FROM afya_m_pharmacy;
        REVOKE UPDATE, DELETE, TRUNCATE ON pharmacy.dispensings FROM afya_m_pharmacy;
    END IF;
END $$;
