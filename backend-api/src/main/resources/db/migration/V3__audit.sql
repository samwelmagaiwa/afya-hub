-- Audit module (HCP-CLIN-002 section 23, HCP-ARCH-003 section 31.10). Append-only and hash-chained:
--  * a trigger refuses UPDATE, DELETE and TRUNCATE for every role, including the owner;
--  * the module role has no UPDATE, DELETE or TRUNCATE right;
--  * each row stores the hash of the previous row, so an edit that bypasses the trigger breaks the chain
--    and is found by the verification endpoint.

CREATE TABLE audit.audit_events (
    seq            bigint GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    id             uuid NOT NULL UNIQUE,
    occurred_at    timestamptz NOT NULL,
    actor_user_id  uuid,
    action         varchar(64) NOT NULL,
    outcome        varchar(8) NOT NULL CHECK (outcome IN ('SUCCESS', 'DENIED', 'FAILURE')),
    resource_type  varchar(48),
    resource_id    varchar(64),
    purpose        varchar(64),
    correlation_id varchar(64),
    details        text NOT NULL DEFAULT '{}',   -- canonical JSON (sorted keys): the hash covers exactly this text
    prev_hash      char(64) NOT NULL,
    hash           char(64) NOT NULL UNIQUE
);

CREATE INDEX audit_events_actor_idx ON audit.audit_events (actor_user_id, seq DESC);
CREATE INDEX audit_events_action_idx ON audit.audit_events (action, seq DESC);

CREATE FUNCTION audit.refuse_change() RETURNS trigger
    LANGUAGE plpgsql AS $$
BEGIN
    RAISE EXCEPTION 'audit_events is append-only' USING ERRCODE = 'insufficient_privilege';
END $$;

CREATE TRIGGER audit_events_no_update BEFORE UPDATE OR DELETE ON audit.audit_events
    FOR EACH ROW EXECUTE FUNCTION audit.refuse_change();
CREATE TRIGGER audit_events_no_truncate BEFORE TRUNCATE ON audit.audit_events
    FOR EACH STATEMENT EXECUTE FUNCTION audit.refuse_change();

DO $$
BEGIN
    IF EXISTS (SELECT 1 FROM pg_roles WHERE rolname = 'afya_m_audit') THEN
        REVOKE UPDATE, DELETE, TRUNCATE ON audit.audit_events FROM afya_m_audit;
    END IF;
END $$;
