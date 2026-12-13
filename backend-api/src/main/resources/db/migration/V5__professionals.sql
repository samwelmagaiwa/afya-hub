-- Professional registry (HCP-ARCH-003 section 8, figure 5; HCP-CLIN-002 sections 3, 5, 17, 21).
-- Source facts (registration, validity, source reference) are written only by a verification officer's decision;
-- the applicant cannot change them. The registration number is encrypted; a keyed hash detects duplicate claims.

CREATE TABLE professionals.registry_lookups (
    id                      uuid PRIMARY KEY,
    user_id                 uuid NOT NULL,
    profession_code         varchar(32) NOT NULL,
    jurisdiction            varchar(16) NOT NULL CHECK (jurisdiction IN ('TZ-MAINLAND', 'TZ-ZANZIBAR')),
    authority_code          varchar(24) NOT NULL,
    registration_number_enc text NOT NULL,
    registration_number_bidx char(64) NOT NULL,
    outcome                 varchar(24) NOT NULL,
    created_at              timestamptz NOT NULL DEFAULT now(),
    expires_at              timestamptz NOT NULL,
    used_at                 timestamptz
);

CREATE INDEX registry_lookups_user_idx ON professionals.registry_lookups (user_id, created_at DESC);

CREATE TABLE professionals.professional_profiles (
    id                    uuid PRIMARY KEY,
    user_id               uuid NOT NULL UNIQUE,
    profession_code       varchar(32) NOT NULL,
    jurisdiction          varchar(16) NOT NULL CHECK (jurisdiction IN ('TZ-MAINLAND', 'TZ-ZANZIBAR')),
    display_name          varchar(120) NOT NULL,
    qualification_summary varchar(500),
    profile_status        varchar(16) NOT NULL
        CHECK (profile_status IN ('SUBMITTED', 'INFO_REQUESTED', 'VERIFIED', 'REJECTED', 'SUSPENDED')),
    duplicate_claim       boolean NOT NULL DEFAULT false,
    submitted_at          timestamptz NOT NULL,
    decided_at            timestamptz,
    version               bigint NOT NULL DEFAULT 0
);

CREATE INDEX professional_profiles_status_idx ON professionals.professional_profiles (profile_status, submitted_at);

CREATE TABLE professionals.professional_registrations (
    id                       uuid PRIMARY KEY,
    professional_id          uuid NOT NULL UNIQUE REFERENCES professionals.professional_profiles (id),
    authority_code           varchar(24) NOT NULL,
    registration_number_enc  text NOT NULL,
    registration_number_bidx char(64) NOT NULL,
    raw_status               varchar(64),
    normalized_status        varchar(16) NOT NULL DEFAULT 'UNVERIFIED'
        CHECK (normalized_status IN ('UNVERIFIED', 'ACTIVE', 'SUSPENDED')),
    valid_from               date,
    valid_to                 date,
    source_checked_at        timestamptz,
    source_reference         varchar(200),
    restrictions             varchar(300),
    is_verified              boolean NOT NULL DEFAULT false
);

CREATE INDEX professional_registrations_bidx_idx
    ON professionals.professional_registrations (authority_code, registration_number_bidx);

-- At most one verified holder per registration number.
CREATE UNIQUE INDEX professional_registrations_one_verified_holder
    ON professionals.professional_registrations (authority_code, registration_number_bidx) WHERE is_verified;

CREATE TABLE professionals.professional_verification_events (
    id                 uuid PRIMARY KEY,
    professional_id    uuid NOT NULL REFERENCES professionals.professional_profiles (id),
    event_type         varchar(24) NOT NULL,
    actor_user_id      uuid NOT NULL,
    source_reference   varchar(200),
    reason             varchar(300),
    outcome_status     varchar(16) NOT NULL,
    occurred_at        timestamptz NOT NULL DEFAULT now()
);

CREATE INDEX professional_verification_events_idx
    ON professionals.professional_verification_events (professional_id, occurred_at);

-- Append-only: verification history is evidence (HCP-CLIN-002 section 17).
CREATE FUNCTION professionals.refuse_change() RETURNS trigger
    LANGUAGE plpgsql AS $$
BEGIN
    RAISE EXCEPTION 'professional_verification_events is append-only' USING ERRCODE = 'insufficient_privilege';
END $$;

CREATE TRIGGER professional_verification_events_no_change
    BEFORE UPDATE OR DELETE ON professionals.professional_verification_events
    FOR EACH ROW EXECUTE FUNCTION professionals.refuse_change();

DO $$
BEGIN
    IF EXISTS (SELECT 1 FROM pg_roles WHERE rolname = 'afya_m_professionals') THEN
        REVOKE UPDATE, DELETE, TRUNCATE ON professionals.professional_verification_events FROM afya_m_professionals;
    END IF;
END $$;
