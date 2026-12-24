-- Phase 6 slice B: medicine catalogue, pharmacy stock and recalls (threat model: docs/security/PHASE6B_THREAT_MODEL.md).
-- The catalogue starts empty: entries are added and approved by two different clinical reviewers. Nothing here refers to
-- another module's tables; facility and user are ids.

CREATE TABLE pharmacy.medicines (
    id                    uuid PRIMARY KEY,
    ingredient            varchar(120) NOT NULL,
    brand                 varchar(120),
    strength              varchar(60)  NOT NULL,
    dosage_form           varchar(16)  NOT NULL CHECK (dosage_form IN ('TABLET', 'CAPSULE', 'SYRUP', 'SUSPENSION',
                                        'INJECTION', 'CREAM', 'OINTMENT', 'DROPS', 'INHALER', 'SUPPOSITORY', 'POWDER',
                                        'OTHER')),
    pack_size             integer      NOT NULL CHECK (pack_size BETWEEN 1 AND 10000),
    pack_unit             varchar(24)  NOT NULL,
    prescription_required boolean      NOT NULL,
    controlled            boolean      NOT NULL,
    restricted            boolean      NOT NULL,
    created_by            uuid         NOT NULL,
    created_at            timestamptz  NOT NULL
);
-- The same product cannot be entered twice.
CREATE UNIQUE INDEX medicines_product_uq ON pharmacy.medicines
    (lower(ingredient), lower(coalesce(brand, '')), lower(strength), dosage_form, pack_size, lower(pack_unit));

-- Approval and withdrawal are facts of their own; the status of an entry is derived from them.
CREATE TABLE pharmacy.medicine_events (
    medicine_id uuid        NOT NULL REFERENCES pharmacy.medicines (id),
    event       varchar(16) NOT NULL CHECK (event IN ('APPROVED', 'WITHDRAWN')),
    recorded_by uuid        NOT NULL,
    recorded_at timestamptz NOT NULL,
    PRIMARY KEY (medicine_id, event)
);

CREATE TABLE pharmacy.medicine_recalls (
    medicine_id  uuid        NOT NULL REFERENCES pharmacy.medicines (id),
    batch_number varchar(40) NOT NULL,
    -- Recalls are matched on letters and digits only, so "AB-123", "ab 123" and "AB123" are one batch.
    batch_key    varchar(40) GENERATED ALWAYS AS (regexp_replace(batch_number, '[^A-Z0-9]', '', 'g')) STORED,
    recalled_by  uuid        NOT NULL,
    recalled_at  timestamptz NOT NULL,
    PRIMARY KEY (medicine_id, batch_number),
    CONSTRAINT medicine_recalls_upper_ck CHECK (batch_number = upper(batch_number))
);
CREATE INDEX medicine_recalls_batch_idx ON pharmacy.medicine_recalls (batch_key);

-- What a pharmacy says it has now; one row for each medicine and batch. Every write is also kept in stock_changes.
CREATE TABLE pharmacy.stock (
    facility_id    uuid        NOT NULL,
    medicine_id    uuid        NOT NULL REFERENCES pharmacy.medicines (id),
    batch_number   varchar(40) NOT NULL,
    batch_key      varchar(40) GENERATED ALWAYS AS (regexp_replace(batch_number, '[^A-Z0-9]', '', 'g')) STORED,
    expiry_date    date        NOT NULL,
    quantity       integer     NOT NULL CHECK (quantity BETWEEN 0 AND 1000000),
    unit_price_tzs integer     NOT NULL CHECK (unit_price_tzs BETWEEN 1 AND 100000000),
    verified_by    uuid        NOT NULL,
    verified_at    timestamptz NOT NULL,
    PRIMARY KEY (facility_id, medicine_id, batch_number),
    CONSTRAINT stock_upper_ck CHECK (batch_number = upper(batch_number))
);
CREATE INDEX stock_medicine_idx ON pharmacy.stock (medicine_id, facility_id) WHERE quantity > 0;

CREATE TABLE pharmacy.stock_changes (
    seq            bigserial PRIMARY KEY,
    facility_id    uuid        NOT NULL,
    medicine_id    uuid        NOT NULL,
    batch_number   varchar(40) NOT NULL,
    expiry_date    date        NOT NULL,
    quantity       integer     NOT NULL,
    unit_price_tzs integer     NOT NULL,
    changed_by     uuid        NOT NULL,
    changed_at     timestamptz NOT NULL
);

CREATE TRIGGER medicines_no_change BEFORE UPDATE OR DELETE ON pharmacy.medicines
    FOR EACH ROW EXECUTE FUNCTION pharmacy.refuse_change();
CREATE TRIGGER medicine_events_no_change BEFORE UPDATE OR DELETE ON pharmacy.medicine_events
    FOR EACH ROW EXECUTE FUNCTION pharmacy.refuse_change();
CREATE TRIGGER medicine_recalls_no_change BEFORE UPDATE OR DELETE ON pharmacy.medicine_recalls
    FOR EACH ROW EXECUTE FUNCTION pharmacy.refuse_change();
CREATE TRIGGER stock_changes_no_change BEFORE UPDATE OR DELETE ON pharmacy.stock_changes
    FOR EACH ROW EXECUTE FUNCTION pharmacy.refuse_change();

DO $$
BEGIN
    IF EXISTS (SELECT 1 FROM pg_roles WHERE rolname = 'afya_m_pharmacy') THEN
        REVOKE UPDATE, DELETE, TRUNCATE ON pharmacy.medicines FROM afya_m_pharmacy;
        REVOKE UPDATE, DELETE, TRUNCATE ON pharmacy.medicine_events FROM afya_m_pharmacy;
        REVOKE UPDATE, DELETE, TRUNCATE ON pharmacy.medicine_recalls FROM afya_m_pharmacy;
        REVOKE UPDATE, DELETE, TRUNCATE ON pharmacy.stock_changes FROM afya_m_pharmacy;
        REVOKE DELETE, TRUNCATE ON pharmacy.stock FROM afya_m_pharmacy;
    END IF;
END $$;
