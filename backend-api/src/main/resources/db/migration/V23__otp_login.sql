-- Phone-number and one-time-code sign-in (docs/security/OTP_LOGIN_THREAT_MODEL.md).
-- The code itself is never stored: only a keyed hash of challenge id and code. The phone number is encrypted, with a keyed
-- hash (blind index) for the limits. Device and source address are kept only as keyed hashes. Rows live 24 hours.
CREATE TABLE identity.otp_challenges (
    id             uuid        PRIMARY KEY,
    phone_index    varchar(64) NOT NULL,
    phone_enc      text        NOT NULL,
    device_index   varchar(64) NOT NULL,
    source_index   varchar(64) NOT NULL,
    code_hash      varchar(64) NOT NULL,
    state          varchar(10) NOT NULL DEFAULT 'ACTIVE' CHECK (state IN ('ACTIVE', 'USED', 'LOCKED', 'REPLACED')),
    wrong_attempts integer     NOT NULL DEFAULT 0 CHECK (wrong_attempts BETWEEN 0 AND 20),
    created_at     timestamptz NOT NULL,
    expires_at     timestamptz NOT NULL,
    used_at        timestamptz,
    CHECK (expires_at > created_at)
);
CREATE INDEX otp_challenges_phone ON identity.otp_challenges (phone_index, created_at);
CREATE INDEX otp_challenges_device ON identity.otp_challenges (device_index, created_at);
CREATE INDEX otp_challenges_source ON identity.otp_challenges (source_index, created_at);
CREATE INDEX otp_challenges_created ON identity.otp_challenges (created_at);

-- The sandbox sender's outbox (development and tests only). It holds the message text, which contains the code, and is
-- therefore never filled when the sandbox sender is off.
CREATE TABLE identity.sandbox_sms (
    id         bigint GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    phone_mask varchar(16)   NOT NULL,
    body       varchar(320)  NOT NULL,
    created_at timestamptz   NOT NULL
);
CREATE INDEX sandbox_sms_created ON identity.sandbox_sms (created_at);

DO $$
BEGIN
    IF EXISTS (SELECT 1 FROM pg_roles WHERE rolname = 'afya_m_identity') THEN
        REVOKE TRUNCATE ON identity.otp_challenges FROM afya_m_identity;
        REVOKE TRUNCATE ON identity.sandbox_sms FROM afya_m_identity;
    END IF;
END $$;
