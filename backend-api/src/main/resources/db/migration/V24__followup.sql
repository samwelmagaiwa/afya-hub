-- Phase 7 slice A: care episodes and follow-ups (threat model: docs/security/PHASE7A_THREAT_MODEL.md).
-- Nothing here refers to another module's tables: encounter, patient, professional and facility are ids copied when the
-- episode is opened. Titles, questions, answers and notes are health information and are stored encrypted.
-- Every fact (opening, follow-up, response, review, cancellation, closure) is its own append-only row; the status of a
-- follow-up is derived from them and from the clock, never stored.

CREATE TABLE followup.care_episodes (
    seq               bigserial    NOT NULL UNIQUE,
    id                uuid PRIMARY KEY,
    encounter_id      uuid         NOT NULL UNIQUE,
    patient_id        uuid         NOT NULL,
    subject_id        uuid         NOT NULL,
    subject_public_id varchar(32)  NOT NULL,
    professional_id   uuid         NOT NULL,
    facility_id       uuid         NOT NULL,
    title_enc         text         NOT NULL,
    opened_at         timestamptz  NOT NULL
);
CREATE INDEX care_episodes_professional_idx ON followup.care_episodes (professional_id, opened_at DESC);
CREATE INDEX care_episodes_patient_idx ON followup.care_episodes (patient_id, opened_at DESC);

CREATE TABLE followup.care_episode_closures (
    episode_id      uuid PRIMARY KEY REFERENCES followup.care_episodes (id),
    professional_id uuid        NOT NULL,
    closed_at       timestamptz NOT NULL
);

CREATE TABLE followup.follow_ups (
    seq             bigserial    NOT NULL UNIQUE,
    id              uuid PRIMARY KEY,
    episode_id      uuid         NOT NULL REFERENCES followup.care_episodes (id),
    channel         varchar(10)  NOT NULL CHECK (channel IN ('IN_APP')),
    due_at          timestamptz  NOT NULL,
    question_count  smallint     NOT NULL CHECK (question_count BETWEEN 1 AND 10),
    questions_enc   text         NOT NULL,
    created_by      uuid         NOT NULL,
    created_at      timestamptz  NOT NULL,
    CONSTRAINT follow_ups_due_ck CHECK (due_at > created_at AND due_at <= created_at + interval '181 days')
);
CREATE INDEX follow_ups_episode_idx ON followup.follow_ups (episode_id, due_at);
CREATE INDEX follow_ups_due_idx ON followup.follow_ups (due_at);

CREATE TABLE followup.follow_up_cancellations (
    follow_up_id    uuid PRIMARY KEY REFERENCES followup.follow_ups (id),
    professional_id uuid        NOT NULL,
    cancelled_at    timestamptz NOT NULL
);

-- One response per follow-up. The red flag is computed by the server from the clinician's thresholds.
CREATE TABLE followup.follow_up_responses (
    follow_up_id    uuid PRIMARY KEY REFERENCES followup.follow_ups (id),
    responder_user  uuid        NOT NULL,
    answers_enc     text        NOT NULL,
    red_flag        boolean     NOT NULL,
    responded_at    timestamptz NOT NULL
);
CREATE INDEX follow_up_responses_flag_idx ON followup.follow_up_responses (responded_at) WHERE red_flag;

CREATE TABLE followup.follow_up_reviews (
    follow_up_id    uuid PRIMARY KEY REFERENCES followup.follow_up_responses (follow_up_id),
    professional_id uuid        NOT NULL,
    action          varchar(24) NOT NULL CHECK (action IN ('NO_FURTHER_ACTION', 'BOOK_VISIT', 'PHONE_CALL_MADE', 'SENT_TO_EMERGENCY_CARE')),
    note_enc        text,
    reviewed_at     timestamptz NOT NULL
);

CREATE FUNCTION followup.refuse_change() RETURNS trigger
    LANGUAGE plpgsql AS $$
BEGIN
    RAISE EXCEPTION '% is append-only', TG_TABLE_NAME USING ERRCODE = 'insufficient_privilege';
END $$;

CREATE TRIGGER care_episodes_no_change BEFORE UPDATE OR DELETE ON followup.care_episodes
    FOR EACH ROW EXECUTE FUNCTION followup.refuse_change();
CREATE TRIGGER care_episode_closures_no_change BEFORE UPDATE OR DELETE ON followup.care_episode_closures
    FOR EACH ROW EXECUTE FUNCTION followup.refuse_change();
CREATE TRIGGER follow_ups_no_change BEFORE UPDATE OR DELETE ON followup.follow_ups
    FOR EACH ROW EXECUTE FUNCTION followup.refuse_change();
CREATE TRIGGER follow_up_cancellations_no_change BEFORE UPDATE OR DELETE ON followup.follow_up_cancellations
    FOR EACH ROW EXECUTE FUNCTION followup.refuse_change();
CREATE TRIGGER follow_up_responses_no_change BEFORE UPDATE OR DELETE ON followup.follow_up_responses
    FOR EACH ROW EXECUTE FUNCTION followup.refuse_change();
CREATE TRIGGER follow_up_reviews_no_change BEFORE UPDATE OR DELETE ON followup.follow_up_reviews
    FOR EACH ROW EXECUTE FUNCTION followup.refuse_change();

CREATE TABLE followup.idempotency_keys (
    user_id      uuid        NOT NULL,
    idem_key     varchar(64) NOT NULL,
    request_hash char(64)    NOT NULL,
    resource_id  uuid        NOT NULL,
    created_at   timestamptz NOT NULL,
    PRIMARY KEY (user_id, idem_key)
);

DO $$
BEGIN
    IF EXISTS (SELECT 1 FROM pg_roles WHERE rolname = 'afya_m_followup') THEN
        REVOKE UPDATE, DELETE, TRUNCATE ON followup.care_episodes FROM afya_m_followup;
        REVOKE UPDATE, DELETE, TRUNCATE ON followup.care_episode_closures FROM afya_m_followup;
        REVOKE UPDATE, DELETE, TRUNCATE ON followup.follow_ups FROM afya_m_followup;
        REVOKE UPDATE, DELETE, TRUNCATE ON followup.follow_up_cancellations FROM afya_m_followup;
        REVOKE UPDATE, DELETE, TRUNCATE ON followup.follow_up_responses FROM afya_m_followup;
        REVOKE UPDATE, DELETE, TRUNCATE ON followup.follow_up_reviews FROM afya_m_followup;
    END IF;
END $$;
