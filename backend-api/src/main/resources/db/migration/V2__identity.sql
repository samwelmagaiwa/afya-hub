-- Identity module (HCP-ARCH-003 section 8, figure 5). Credentials, passwords and MFA secrets stay in Keycloak.
-- This schema holds only the platform account linked to the Keycloak subject and the role mapping.

CREATE TABLE identity.users (
    id                uuid PRIMARY KEY,
    keycloak_subject  varchar(64) NOT NULL UNIQUE,
    status            varchar(16) NOT NULL DEFAULT 'ACTIVE' CHECK (status IN ('ACTIVE', 'SUSPENDED')),
    created_at        timestamptz NOT NULL DEFAULT now(),
    status_changed_at timestamptz,
    version           bigint NOT NULL DEFAULT 0
);

CREATE TABLE identity.roles (
    code varchar(32) PRIMARY KEY,
    name varchar(80) NOT NULL
);

INSERT INTO identity.roles (code, name) VALUES
    ('PLATFORM_ADMIN',       'Platform administrator'),
    ('VERIFICATION_OFFICER', 'Verification officer'),
    ('CLINICAL_REVIEWER',    'Clinical reviewer'),
    ('SUPPORT_AGENT',        'Support agent'),
    ('COMPLIANCE_OFFICER',   'Compliance officer'),
    ('DPO_SECURITY_OFFICER', 'DPO / security officer');

CREATE TABLE identity.user_roles (
    user_id    uuid NOT NULL REFERENCES identity.users (id),
    role_code  varchar(32) NOT NULL REFERENCES identity.roles (code),
    granted_by uuid REFERENCES identity.users (id),   -- null only for the bootstrap administrator
    granted_at timestamptz NOT NULL DEFAULT now(),
    PRIMARY KEY (user_id, role_code)
);

-- The role catalogue is reference data: the application may read it, never change it.
DO $$
BEGIN
    IF EXISTS (SELECT 1 FROM pg_roles WHERE rolname = 'afya_m_identity') THEN
        REVOKE INSERT, UPDATE, DELETE, TRUNCATE ON identity.roles FROM afya_m_identity;
    END IF;
END $$;
