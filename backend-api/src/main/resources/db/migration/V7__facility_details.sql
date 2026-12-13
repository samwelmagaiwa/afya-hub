-- Facility registry, second part (HCP-PRD-001 section 7): affiliation details, licences that can be added and
-- reviewed after registration, operating hours, branches, and an append-only history of changes to the fields a
-- facility owns (address, location, names, hours, branches).

-- ---- affiliation details ----
ALTER TABLE facilities.facility_affiliations
    ADD COLUMN start_date       date        NOT NULL DEFAULT CURRENT_DATE,
    ADD COLUMN work_arrangement varchar(12) NOT NULL DEFAULT 'EMPLOYEE'
        CHECK (work_arrangement IN ('EMPLOYEE', 'CONTRACTOR', 'VISITING', 'LOCUM')),
    ADD COLUMN is_current       boolean     NOT NULL DEFAULT true,
    ADD COLUMN end_date         date;

ALTER TABLE facilities.facility_affiliations
    ADD CONSTRAINT facility_affiliations_period CHECK (
        (is_current AND end_date IS NULL)
        OR (NOT is_current AND end_date IS NOT NULL AND end_date >= start_date));

-- ---- licences: a status of their own, decided by a verification officer ----
ALTER TABLE facilities.facility_licences
    ADD COLUMN status           varchar(10) NOT NULL DEFAULT 'SUBMITTED'
        CHECK (status IN ('SUBMITTED', 'VERIFIED', 'REJECTED')),
    ADD COLUMN decided_by       uuid,
    ADD COLUMN decided_at       timestamptz,
    ADD COLUMN decision_reason  varchar(300),
    ADD COLUMN source_reference varchar(200);

CREATE UNIQUE INDEX facility_licences_unique
    ON facilities.facility_licences (facility_id, lower(authority), lower(licence_number));

-- ---- operating hours: one row per weekday (1 = Monday ... 7 = Sunday), same-day opening only ----
CREATE TABLE facilities.facility_operating_hours (
    facility_id uuid     NOT NULL REFERENCES facilities.healthcare_facilities (id),
    weekday     smallint NOT NULL CHECK (weekday BETWEEN 1 AND 7),
    opens       time     NOT NULL,
    closes      time     NOT NULL,
    PRIMARY KEY (facility_id, weekday),
    CHECK (opens < closes)
);

-- ---- branches ----
CREATE TABLE facilities.facility_branches (
    id           uuid PRIMARY KEY,
    facility_id  uuid         NOT NULL REFERENCES facilities.healthcare_facilities (id),
    name         varchar(120) NOT NULL,
    address_text varchar(240) NOT NULL,
    location     geography(Point, 4326) NOT NULL,
    status       varchar(8)   NOT NULL DEFAULT 'ACTIVE' CHECK (status IN ('ACTIVE', 'CLOSED')),
    created_at   timestamptz  NOT NULL DEFAULT now(),
    closed_at    timestamptz
);

CREATE UNIQUE INDEX facility_branches_name_unique ON facilities.facility_branches (facility_id, lower(name));
CREATE INDEX facility_branches_location_idx ON facilities.facility_branches USING gist (location);

-- ---- change history: who changed which facility-owned field, from what to what ----
CREATE TABLE facilities.facility_change_events (
    id          uuid PRIMARY KEY,
    facility_id uuid         NOT NULL REFERENCES facilities.healthcare_facilities (id),
    changed_by  uuid         NOT NULL,
    changed_at  timestamptz  NOT NULL,
    field       varchar(32)  NOT NULL,
    old_value   varchar(300),
    new_value   varchar(300)
);

CREATE INDEX facility_change_events_facility_idx ON facilities.facility_change_events (facility_id, changed_at DESC);

CREATE FUNCTION facilities.refuse_change() RETURNS trigger
    LANGUAGE plpgsql AS $$
BEGIN
    RAISE EXCEPTION 'facility_change_events is append-only' USING ERRCODE = 'insufficient_privilege';
END $$;

CREATE TRIGGER facility_change_events_no_change
    BEFORE UPDATE OR DELETE ON facilities.facility_change_events
    FOR EACH ROW EXECUTE FUNCTION facilities.refuse_change();

DO $$
BEGIN
    IF EXISTS (SELECT 1 FROM pg_roles WHERE rolname = 'afya_m_facilities') THEN
        REVOKE UPDATE, DELETE, TRUNCATE ON facilities.facility_change_events FROM afya_m_facilities;
    END IF;
END $$;
