-- Facility registry (HCP-ARCH-003 section 8, figure 6; HCP-PRD-001 section 7; HCP-CLIN-002 section 6).
-- A facility is verified independently of the professionals who work there. Facility context for authorization
-- always comes from facility_members, never from a client-supplied id.

CREATE TABLE facilities.healthcare_facilities (
    id              uuid PRIMARY KEY,
    legal_name      varchar(160) NOT NULL,
    trading_name    varchar(160),
    facility_type   varchar(24) NOT NULL
        CHECK (facility_type IN ('HOSPITAL', 'CLINIC', 'DISPENSARY', 'PHARMACY', 'LABORATORY', 'DIAGNOSTIC_CENTRE')),
    jurisdiction    varchar(16) NOT NULL CHECK (jurisdiction IN ('TZ-MAINLAND', 'TZ-ZANZIBAR')),
    hfr_identifier  varchar(32),
    address_text    varchar(240) NOT NULL,
    location        geography(Point, 4326) NOT NULL,
    status          varchar(12) NOT NULL DEFAULT 'SUBMITTED'
        CHECK (status IN ('SUBMITTED', 'VERIFIED', 'REJECTED', 'SUSPENDED')),
    created_by      uuid NOT NULL,
    submitted_at    timestamptz NOT NULL,
    decided_by      uuid,
    decided_at      timestamptz,
    decision_reason varchar(300),
    source_reference varchar(200),
    version         bigint NOT NULL DEFAULT 0
);

CREATE INDEX healthcare_facilities_location_idx ON facilities.healthcare_facilities USING gist (location);
CREATE INDEX healthcare_facilities_status_idx ON facilities.healthcare_facilities (status, submitted_at);
CREATE UNIQUE INDEX healthcare_facilities_hfr_unique
    ON facilities.healthcare_facilities (jurisdiction, hfr_identifier) WHERE hfr_identifier IS NOT NULL;

CREATE TABLE facilities.facility_licences (
    id             uuid PRIMARY KEY,
    facility_id    uuid NOT NULL REFERENCES facilities.healthcare_facilities (id),
    authority      varchar(60) NOT NULL,
    licence_type   varchar(60) NOT NULL,
    licence_number varchar(60) NOT NULL,
    valid_to       date NOT NULL,
    created_at     timestamptz NOT NULL DEFAULT now()
);

CREATE TABLE facilities.facility_members (
    facility_id uuid NOT NULL REFERENCES facilities.healthcare_facilities (id),
    user_id     uuid NOT NULL,
    member_role varchar(8) NOT NULL CHECK (member_role IN ('ADMIN', 'STAFF')),
    status      varchar(8) NOT NULL DEFAULT 'ACTIVE' CHECK (status IN ('ACTIVE', 'REMOVED')),
    created_at  timestamptz NOT NULL DEFAULT now(),
    PRIMARY KEY (facility_id, user_id)
);

CREATE INDEX facility_members_user_idx ON facilities.facility_members (user_id);

CREATE TABLE facilities.facility_affiliations (
    id               uuid PRIMARY KEY,
    facility_id      uuid NOT NULL REFERENCES facilities.healthcare_facilities (id),
    professional_id  uuid NOT NULL,
    user_id          uuid NOT NULL,
    role_at_facility varchar(60) NOT NULL,
    department       varchar(60),
    status           varchar(10) NOT NULL DEFAULT 'PENDING'
        CHECK (status IN ('PENDING', 'APPROVED', 'REJECTED', 'ENDED')),
    requested_at     timestamptz NOT NULL,
    decided_by       uuid,
    decided_at       timestamptz,
    version          bigint NOT NULL DEFAULT 0
);

-- One open request or approved affiliation per professional and facility.
CREATE UNIQUE INDEX facility_affiliations_open_unique
    ON facilities.facility_affiliations (facility_id, professional_id) WHERE status IN ('PENDING', 'APPROVED');
CREATE INDEX facility_affiliations_facility_idx ON facilities.facility_affiliations (facility_id, status);
