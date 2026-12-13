-- What a facility says it offers (HCP-PRD-001 section 8, HCP-CLIN-002 section 6). These are the facility's own claims,
-- shown as claims; the facility itself is verified separately. One row per service family and delivery mode.
-- The facility type that may offer a family is checked in the application (ServiceFamily), where it can be tested and
-- explained; the database keeps the allowed values and the uniqueness.

CREATE TABLE facilities.facility_services (
    facility_id uuid        NOT NULL REFERENCES facilities.healthcare_facilities (id),
    family      varchar(16) NOT NULL
        CHECK (family IN ('CONSULTATION', 'NURSING', 'PHYSIOTHERAPY', 'PHARMACY', 'LABORATORY', 'RADIOLOGY')),
    mode        varchar(16) NOT NULL CHECK (mode IN ('FACILITY', 'HOME_VISIT', 'TELE_CONSULT')),
    created_at  timestamptz NOT NULL DEFAULT now(),
    PRIMARY KEY (facility_id, family, mode)
);

CREATE INDEX facility_services_family_idx ON facilities.facility_services (family, mode, facility_id);
