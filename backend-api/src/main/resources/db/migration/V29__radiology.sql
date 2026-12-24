-- Phase 7 slice C: radiology referrals and reports (threat model: docs/security/PHASE7C_THREAT_MODEL.md).
-- The image system of the centre stays the system of record: no image and no address of one is stored here.

CREATE TABLE radiology.examinations (
    id          uuid PRIMARY KEY,
    code        varchar(32)  NOT NULL,
    name        varchar(120) NOT NULL,
    modality    varchar(16)  NOT NULL
        CHECK (modality IN ('XRAY', 'ULTRASOUND', 'CT', 'MRI', 'MAMMOGRAPHY', 'FLUOROSCOPY')),
    preparation varchar(500),
    created_by  uuid         NOT NULL,
    created_at  timestamptz  NOT NULL
);
CREATE UNIQUE INDEX examinations_code_uq ON radiology.examinations (upper(code));

CREATE TABLE radiology.examination_events (
    examination_id uuid        NOT NULL REFERENCES radiology.examinations (id),
    event          varchar(16) NOT NULL CHECK (event IN ('APPROVED', 'WITHDRAWN')),
    recorded_by    uuid        NOT NULL,
    recorded_at    timestamptz NOT NULL,
    PRIMARY KEY (examination_id, event)
);

CREATE TABLE radiology.centre_examinations (
    facility_id    uuid        NOT NULL,
    examination_id uuid        NOT NULL REFERENCES radiology.examinations (id),
    price_tzs      integer     NOT NULL CHECK (price_tzs BETWEEN 0 AND 100000000),
    offered        boolean     NOT NULL,
    updated_by     uuid        NOT NULL,
    updated_at     timestamptz NOT NULL,
    PRIMARY KEY (facility_id, examination_id)
);

CREATE TABLE radiology.orders (
    id                uuid PRIMARY KEY,
    encounter_id      uuid         NOT NULL,
    patient_id        uuid         NOT NULL,
    subject_id        uuid         NOT NULL,
    patient_public_id varchar(32)  NOT NULL,
    facility_id       uuid         NOT NULL,
    examination_id    uuid         NOT NULL REFERENCES radiology.examinations (id),
    ordered_by        uuid         NOT NULL,
    professional_id   uuid         NOT NULL,
    clinician_name    varchar(200) NOT NULL,
    created_at        timestamptz  NOT NULL
);
CREATE INDEX imaging_orders_encounter_idx ON radiology.orders (encounter_id);
CREATE INDEX imaging_orders_patient_idx ON radiology.orders (patient_id, created_at DESC);
CREATE INDEX imaging_orders_facility_idx ON radiology.orders (facility_id, created_at DESC);

CREATE TABLE radiology.cancellations (
    order_id     uuid PRIMARY KEY REFERENCES radiology.orders (id),
    cancelled_by uuid        NOT NULL,
    cancelled_at timestamptz NOT NULL
);

CREATE TABLE radiology.schedules (
    id            uuid PRIMARY KEY,
    order_id      uuid        NOT NULL REFERENCES radiology.orders (id),
    scheduled_for timestamptz NOT NULL,
    scheduled_by  uuid        NOT NULL,
    recorded_at   timestamptz NOT NULL
);
CREATE INDEX schedules_order_idx ON radiology.schedules (order_id, recorded_at);

CREATE TABLE radiology.performances (
    order_id     uuid PRIMARY KEY REFERENCES radiology.orders (id),
    performed_by uuid        NOT NULL,
    performed_at timestamptz NOT NULL
);

CREATE TABLE radiology.reports (
    order_id          uuid         NOT NULL REFERENCES radiology.performances (order_id),
    version           integer      NOT NULL CHECK (version BETWEEN 1 AND 10),
    content_enc       text         NOT NULL,
    critical          boolean      NOT NULL,
    correction_reason varchar(32),
    reported_by       uuid         NOT NULL,
    reporter_name     varchar(200) NOT NULL,
    reported_at       timestamptz  NOT NULL,
    PRIMARY KEY (order_id, version)
);

CREATE TABLE radiology.acknowledgements (
    order_id        uuid        NOT NULL,
    version         integer     NOT NULL,
    acknowledged_by uuid        NOT NULL,
    acknowledged_at timestamptz NOT NULL,
    PRIMARY KEY (order_id, version),
    FOREIGN KEY (order_id, version) REFERENCES radiology.reports (order_id, version)
);

CREATE FUNCTION radiology.refuse_change() RETURNS trigger
    LANGUAGE plpgsql AS $$
BEGIN
    RAISE EXCEPTION 'radiology.% is append-only', TG_TABLE_NAME;
END $$;

DO $$
DECLARE
    t text;
BEGIN
    FOREACH t IN ARRAY ARRAY['examinations', 'examination_events', 'orders', 'cancellations', 'schedules', 'performances',
                             'reports', 'acknowledgements'] LOOP
        EXECUTE format('CREATE TRIGGER %I BEFORE UPDATE OR DELETE ON radiology.%I FOR EACH ROW EXECUTE FUNCTION radiology.refuse_change()',
                       t || '_no_change', t);
        IF EXISTS (SELECT 1 FROM pg_roles WHERE rolname = 'afya_m_radiology') THEN
            EXECUTE format('REVOKE UPDATE, DELETE, TRUNCATE ON radiology.%I FROM afya_m_radiology', t);
        END IF;
    END LOOP;
    IF EXISTS (SELECT 1 FROM pg_roles WHERE rolname = 'afya_m_radiology') THEN
        REVOKE DELETE, TRUNCATE ON radiology.centre_examinations FROM afya_m_radiology;
    END IF;
END $$;
