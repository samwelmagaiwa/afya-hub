-- Phase 7 slice B: laboratory referrals and results (threat model: docs/security/PHASE7B_THREAT_MODEL.md).
-- Encounter, patient, professional and facility are ids in other modules. Everything but the price list is append-only.

CREATE TABLE laboratory.tests (
    id            uuid PRIMARY KEY,
    code          varchar(32)  NOT NULL,
    name          varchar(120) NOT NULL,
    specimen_type varchar(60)  NOT NULL,
    preparation   varchar(500),
    created_by    uuid         NOT NULL,
    created_at    timestamptz  NOT NULL
);
CREATE UNIQUE INDEX tests_code_uq ON laboratory.tests (upper(code));

CREATE TABLE laboratory.test_events (
    test_id     uuid        NOT NULL REFERENCES laboratory.tests (id),
    event       varchar(16) NOT NULL CHECK (event IN ('APPROVED', 'WITHDRAWN')),
    recorded_by uuid        NOT NULL,
    recorded_at timestamptz NOT NULL,
    PRIMARY KEY (test_id, event)
);

CREATE TABLE laboratory.facility_tests (
    facility_id uuid        NOT NULL,
    test_id     uuid        NOT NULL REFERENCES laboratory.tests (id),
    price_tzs   integer     NOT NULL CHECK (price_tzs BETWEEN 0 AND 100000000),
    offered     boolean     NOT NULL,
    updated_by  uuid        NOT NULL,
    updated_at  timestamptz NOT NULL,
    PRIMARY KEY (facility_id, test_id)
);

CREATE TABLE laboratory.orders (
    id                uuid PRIMARY KEY,
    encounter_id      uuid         NOT NULL,
    patient_id        uuid         NOT NULL,
    subject_id        uuid         NOT NULL,
    patient_public_id varchar(32)  NOT NULL,
    facility_id       uuid         NOT NULL,
    ordered_by        uuid         NOT NULL,
    professional_id   uuid         NOT NULL,
    clinician_name    varchar(200) NOT NULL,
    created_at        timestamptz  NOT NULL
);
CREATE INDEX orders_encounter_idx ON laboratory.orders (encounter_id);
CREATE INDEX orders_patient_idx ON laboratory.orders (patient_id, created_at DESC);
CREATE INDEX orders_facility_idx ON laboratory.orders (facility_id, created_at DESC);

CREATE TABLE laboratory.order_tests (
    order_id uuid NOT NULL REFERENCES laboratory.orders (id),
    test_id  uuid NOT NULL REFERENCES laboratory.tests (id),
    PRIMARY KEY (order_id, test_id)
);

CREATE TABLE laboratory.order_cancellations (
    order_id     uuid PRIMARY KEY REFERENCES laboratory.orders (id),
    cancelled_by uuid        NOT NULL,
    cancelled_at timestamptz NOT NULL
);

CREATE TABLE laboratory.specimens (
    id           uuid PRIMARY KEY,
    order_id     uuid        NOT NULL REFERENCES laboratory.orders (id),
    accession    varchar(16) NOT NULL UNIQUE,
    collected_by uuid        NOT NULL,
    collected_at timestamptz NOT NULL
);
CREATE INDEX specimens_order_idx ON laboratory.specimens (order_id);

CREATE TABLE laboratory.specimen_decisions (
    specimen_id uuid PRIMARY KEY REFERENCES laboratory.specimens (id),
    received    boolean     NOT NULL,
    reason      varchar(32),
    decided_by  uuid        NOT NULL,
    decided_at  timestamptz NOT NULL,
    CONSTRAINT specimen_reason_ck CHECK (received = (reason IS NULL))
);

CREATE TABLE laboratory.results (
    order_id          uuid        NOT NULL,
    test_id           uuid        NOT NULL,
    version           integer     NOT NULL CHECK (version BETWEEN 1 AND 20),
    values_enc        text        NOT NULL,
    correction_reason varchar(32),
    entered_by        uuid        NOT NULL,
    entered_at        timestamptz NOT NULL,
    PRIMARY KEY (order_id, test_id, version),
    FOREIGN KEY (order_id, test_id) REFERENCES laboratory.order_tests (order_id, test_id)
);

CREATE TABLE laboratory.authorisations (
    order_id      uuid        NOT NULL,
    test_id       uuid        NOT NULL,
    version       integer     NOT NULL,
    critical      boolean     NOT NULL,
    authorised_by uuid        NOT NULL,
    authorised_at timestamptz NOT NULL,
    PRIMARY KEY (order_id, test_id, version),
    FOREIGN KEY (order_id, test_id, version) REFERENCES laboratory.results (order_id, test_id, version)
);

CREATE TABLE laboratory.acknowledgements (
    order_id        uuid        NOT NULL,
    test_id         uuid        NOT NULL,
    version         integer     NOT NULL,
    acknowledged_by uuid        NOT NULL,
    acknowledged_at timestamptz NOT NULL,
    PRIMARY KEY (order_id, test_id, version),
    FOREIGN KEY (order_id, test_id, version) REFERENCES laboratory.authorisations (order_id, test_id, version)
);

CREATE FUNCTION laboratory.refuse_change() RETURNS trigger
    LANGUAGE plpgsql AS $$
BEGIN
    RAISE EXCEPTION 'laboratory.% is append-only', TG_TABLE_NAME;
END $$;

DO $$
DECLARE
    t text;
BEGIN
    FOREACH t IN ARRAY ARRAY['tests', 'test_events', 'orders', 'order_tests', 'order_cancellations', 'specimens',
                             'specimen_decisions', 'results', 'authorisations', 'acknowledgements'] LOOP
        EXECUTE format('CREATE TRIGGER %I BEFORE UPDATE OR DELETE ON laboratory.%I FOR EACH ROW EXECUTE FUNCTION laboratory.refuse_change()',
                       t || '_no_change', t);
        IF EXISTS (SELECT 1 FROM pg_roles WHERE rolname = 'afya_m_laboratory') THEN
            EXECUTE format('REVOKE UPDATE, DELETE, TRUNCATE ON laboratory.%I FROM afya_m_laboratory', t);
        END IF;
    END LOOP;
    IF EXISTS (SELECT 1 FROM pg_roles WHERE rolname = 'afya_m_laboratory') THEN
        REVOKE DELETE, TRUNCATE ON laboratory.facility_tests FROM afya_m_laboratory;
    END IF;
END $$;

-- HEALTH_LABORATORY_COUNCIL is 25 characters, so no laboratory professional could ever be registered (V5 allowed 24).
ALTER TABLE professionals.registry_lookups ALTER COLUMN authority_code TYPE varchar(40);
ALTER TABLE professionals.professional_registrations ALTER COLUMN authority_code TYPE varchar(40);
