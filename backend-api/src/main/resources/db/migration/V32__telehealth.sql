-- Video visits (docs/security/PHASE6D_THREAT_MODEL.md). Metadata only: no media, token or free text is ever stored.
CREATE TABLE telehealth.sessions (
    id                     uuid PRIMARY KEY,
    appointment_id         uuid         NOT NULL,
    professional_id        uuid         NOT NULL,
    patient_public_id      varchar(32)  NOT NULL,
    subject_relationship   varchar(32),
    provider_name          varchar(200) NOT NULL,
    starts_at              timestamptz  NOT NULL,
    ends_at                timestamptz  NOT NULL,
    channel                varchar(64)  NOT NULL UNIQUE,
    patient_uid            bigint       NOT NULL CHECK (patient_uid BETWEEN 1 AND 4294967295),
    provider_uid           bigint       NOT NULL CHECK (provider_uid BETWEEN 1 AND 4294967295),
    media_key_enc          text,
    status                 varchar(8)   NOT NULL CHECK (status IN ('OPEN', 'ENDED')),
    patient_state          varchar(8)   NOT NULL CHECK (patient_state IN ('ABSENT', 'WAITING', 'ADMITTED')),
    limits_acknowledged_at timestamptz,
    admitted_at            timestamptz,
    outcome                varchar(24)  CHECK (outcome IN ('COMPLETED', 'NEEDS_IN_PERSON', 'TECHNICAL_FAILURE', 'NOT_HELD',
                                                           'APPOINTMENT_CHANGED', 'WINDOW_CLOSED', 'PROVIDER_INELIGIBLE')),
    identity_confirmed     boolean      NOT NULL DEFAULT false,
    ended_at               timestamptz,
    created_at             timestamptz  NOT NULL,
    CHECK (patient_uid <> provider_uid),
    CHECK ((status = 'ENDED') = (ended_at IS NOT NULL)),
    CHECK ((status = 'ENDED') = (outcome IS NOT NULL)),
    -- The media key exists only while the session is open.
    CHECK ((status = 'OPEN') = (media_key_enc IS NOT NULL))
);
CREATE UNIQUE INDEX sessions_one_open_idx ON telehealth.sessions (appointment_id) WHERE status = 'OPEN';
CREATE INDEX sessions_appointment_idx ON telehealth.sessions (appointment_id, created_at DESC);

CREATE TABLE telehealth.session_events (
    id            bigint GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    session_id    uuid        NOT NULL REFERENCES telehealth.sessions (id),
    event         varchar(32) NOT NULL CHECK (event IN ('OPENED', 'WAITING', 'ADMITTED', 'REMOVED', 'TOKEN_ISSUED',
                                                        'CONNECTION_PROBLEM', 'ENDED')),
    actor_side    varchar(8)  NOT NULL CHECK (actor_side IN ('PATIENT', 'PROVIDER', 'SYSTEM')),
    actor_user_id uuid,
    code          varchar(32),
    recorded_at   timestamptz NOT NULL
);
CREATE INDEX session_events_session_idx ON telehealth.session_events (session_id, id);

-- Orders to remove someone from the video provider, written with the change that caused them and retried until the
-- provider accepts or no token could still be valid (ADR-007). A null participant number closes the whole channel.
CREATE TABLE telehealth.revocations (
    id              uuid PRIMARY KEY,
    session_id      uuid        NOT NULL REFERENCES telehealth.sessions (id),
    channel         varchar(64) NOT NULL,
    uid             bigint      CHECK (uid BETWEEN 1 AND 4294967295),
    created_at      timestamptz NOT NULL,
    expires_at      timestamptz NOT NULL,
    next_attempt_at timestamptz NOT NULL,
    attempts        integer     NOT NULL DEFAULT 0,
    done_at         timestamptz,
    result          varchar(8)  CHECK (result IN ('DONE', 'EXPIRED')),
    CHECK ((done_at IS NULL) = (result IS NULL))
);
CREATE INDEX revocations_pending_idx ON telehealth.revocations (next_attempt_at) WHERE done_at IS NULL;

CREATE FUNCTION telehealth.refuse_change() RETURNS trigger
    LANGUAGE plpgsql AS $$
BEGIN
    RAISE EXCEPTION 'telehealth.% is append-only', TG_TABLE_NAME;
END $$;

CREATE TRIGGER session_events_no_change BEFORE UPDATE OR DELETE ON telehealth.session_events
    FOR EACH ROW EXECUTE FUNCTION telehealth.refuse_change();

DO $$
BEGIN
    IF EXISTS (SELECT 1 FROM pg_roles WHERE rolname = 'afya_m_telehealth') THEN
        REVOKE UPDATE, DELETE, TRUNCATE ON telehealth.session_events FROM afya_m_telehealth;
        REVOKE DELETE, TRUNCATE ON telehealth.sessions FROM afya_m_telehealth;
        REVOKE DELETE, TRUNCATE ON telehealth.revocations FROM afya_m_telehealth;
    END IF;
END $$;
