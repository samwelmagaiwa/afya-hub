-- Phase 6 slice C: pharmacy orders, reservation and handover (threat model: docs/security/PHASE6C_THREAT_MODEL.md).
-- Everything here is append-only: the state of an order is what its events say, and a reservation stops counting by time
-- or because its order ended, never because a row was changed.

CREATE TABLE pharmacy.orders (
    id                uuid PRIMARY KEY,
    patient_user_id   uuid        NOT NULL,
    patient_id        uuid        NOT NULL,
    patient_public_id varchar(32) NOT NULL,
    facility_id       uuid        NOT NULL,
    share_id          uuid REFERENCES pharmacy.prescription_shares (id),
    fulfilment        varchar(8)  NOT NULL CHECK (fulfilment IN ('PICKUP', 'DELIVERY')),
    delivery_enc      text,
    created_at        timestamptz NOT NULL,
    CONSTRAINT orders_delivery_ck CHECK ((fulfilment = 'DELIVERY') = (delivery_enc IS NOT NULL))
);
CREATE INDEX orders_patient_idx ON pharmacy.orders (patient_user_id, created_at DESC);
CREATE INDEX orders_facility_idx ON pharmacy.orders (facility_id, created_at DESC);

CREATE TABLE pharmacy.order_lines (
    order_id    uuid    NOT NULL REFERENCES pharmacy.orders (id),
    line_no     integer NOT NULL CHECK (line_no BETWEEN 1 AND 10),
    medicine_id uuid    NOT NULL REFERENCES pharmacy.medicines (id),
    quantity    integer NOT NULL CHECK (quantity BETWEEN 1 AND 20),
    PRIMARY KEY (order_id, line_no),
    UNIQUE (order_id, medicine_id)
);

-- Each thing happens to an order at most once.
CREATE TABLE pharmacy.order_events (
    order_id    uuid        NOT NULL REFERENCES pharmacy.orders (id),
    event       varchar(12) NOT NULL CHECK (event IN ('ACCEPTED', 'REJECTED', 'CONFIRMED', 'READY', 'COMPLETED', 'CANCELLED')),
    recorded_by uuid        NOT NULL,
    recorded_at timestamptz NOT NULL,
    reason      varchar(32),
    PRIMARY KEY (order_id, event)
);

-- The pharmacist's answer to each line, with the price fixed at that moment.
CREATE TABLE pharmacy.order_quotes (
    order_id       uuid    NOT NULL,
    line_no        integer NOT NULL,
    quantity       integer NOT NULL CHECK (quantity BETWEEN 0 AND 20),
    unit_price_tzs integer NOT NULL CHECK (unit_price_tzs BETWEEN 0 AND 100000000),
    PRIMARY KEY (order_id, line_no),
    FOREIGN KEY (order_id, line_no) REFERENCES pharmacy.order_lines (order_id, line_no)
);

CREATE TABLE pharmacy.order_codes (
    order_id uuid PRIMARY KEY REFERENCES pharmacy.orders (id),
    code_enc text NOT NULL
);

CREATE TABLE pharmacy.order_code_failures (
    seq      bigserial PRIMARY KEY,
    order_id uuid        NOT NULL REFERENCES pharmacy.orders (id),
    tried_by uuid        NOT NULL,
    tried_at timestamptz NOT NULL
);
CREATE INDEX order_code_failures_idx ON pharmacy.order_code_failures (order_id);

CREATE TABLE pharmacy.reservations (
    order_id     uuid        NOT NULL REFERENCES pharmacy.orders (id),
    facility_id  uuid        NOT NULL,
    medicine_id  uuid        NOT NULL,
    batch_number varchar(40) NOT NULL,
    quantity     integer     NOT NULL CHECK (quantity > 0),
    expires_at   timestamptz NOT NULL,
    PRIMARY KEY (order_id, medicine_id, batch_number)
);
CREATE INDEX reservations_stock_idx ON pharmacy.reservations (facility_id, medicine_id, expires_at);

DO $$
DECLARE
    t text;
BEGIN
    FOREACH t IN ARRAY ARRAY['orders', 'order_lines', 'order_events', 'order_quotes', 'order_codes', 'order_code_failures',
                             'reservations'] LOOP
        EXECUTE format('CREATE TRIGGER %I BEFORE UPDATE OR DELETE ON pharmacy.%I FOR EACH ROW EXECUTE FUNCTION pharmacy.refuse_change()',
                       t || '_no_change', t);
        IF EXISTS (SELECT 1 FROM pg_roles WHERE rolname = 'afya_m_pharmacy') THEN
            EXECUTE format('REVOKE UPDATE, DELETE, TRUNCATE ON pharmacy.%I FROM afya_m_pharmacy', t);
        END IF;
    END LOOP;
END $$;
