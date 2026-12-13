-- Patient registry (HCP-ARCH-003 section 8, figure 5; HCP-CLIN-002 section 14). The identity vault holds who the
-- patient is, encrypted by the application; the profile holds only the random public Patient ID. The Patient ID
-- is a reference, never a credential.

CREATE TABLE patients.patient_profiles (
    id                       uuid PRIMARY KEY,
    user_id                  uuid NOT NULL UNIQUE,            -- identity.users.id (different schema, no cross-module key)
    patient_public_id        varchar(20) NOT NULL UNIQUE,
    preferred_language       varchar(2) NOT NULL CHECK (preferred_language IN ('sw', 'en')),
    profile_status           varchar(12) NOT NULL DEFAULT 'ACTIVE' CHECK (profile_status IN ('ACTIVE', 'CLOSED')),
    privacy_notice_version   varchar(32) NOT NULL,
    privacy_notice_accepted_at timestamptz NOT NULL,
    created_at               timestamptz NOT NULL DEFAULT now()
);

CREATE TABLE patients.patient_identity (
    patient_id        uuid PRIMARY KEY REFERENCES patients.patient_profiles (id),
    legal_name_enc    text NOT NULL,
    date_of_birth_enc text NOT NULL,
    phone_enc         text NOT NULL,
    phone_bidx        char(64) NOT NULL,
    created_at        timestamptz NOT NULL DEFAULT now()
);

CREATE INDEX patient_identity_phone_idx ON patients.patient_identity (phone_bidx);
