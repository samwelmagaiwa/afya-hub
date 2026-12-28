-- Phase 7 slice D: result notifications and critical-result escalation (docs/security/PHASE7D_THREAT_MODEL.md).
-- The outboxes are delivered and then purged; the escalations are a record and are append-only.

CREATE TABLE laboratory.notification_outbox (
    id                bigserial   PRIMARY KEY,
    kind              varchar(40) NOT NULL,
    recipient_user_id uuid        NOT NULL,
    subject_id        uuid        NOT NULL,
    created_at        timestamptz NOT NULL,
    sent_at           timestamptz,
    attempts          integer     NOT NULL DEFAULT 0
);
CREATE INDEX notification_outbox_pending ON laboratory.notification_outbox (id) WHERE sent_at IS NULL;

CREATE TABLE laboratory.escalations (
    order_id    uuid        NOT NULL,
    test_id     uuid        NOT NULL,
    version     integer     NOT NULL,
    level       integer     NOT NULL CHECK (level BETWEEN 1 AND 20),
    recorded_at timestamptz NOT NULL,
    PRIMARY KEY (order_id, test_id, version, level),
    FOREIGN KEY (order_id, test_id, version) REFERENCES laboratory.authorisations (order_id, test_id, version)
);

CREATE TABLE radiology.notification_outbox (
    id                bigserial   PRIMARY KEY,
    kind              varchar(40) NOT NULL,
    recipient_user_id uuid        NOT NULL,
    subject_id        uuid        NOT NULL,
    created_at        timestamptz NOT NULL,
    sent_at           timestamptz,
    attempts          integer     NOT NULL DEFAULT 0
);
CREATE INDEX notification_outbox_pending ON radiology.notification_outbox (id) WHERE sent_at IS NULL;

CREATE TABLE radiology.escalations (
    order_id    uuid        NOT NULL,
    version     integer     NOT NULL,
    level       integer     NOT NULL CHECK (level BETWEEN 1 AND 20),
    recorded_at timestamptz NOT NULL,
    PRIMARY KEY (order_id, version, level),
    FOREIGN KEY (order_id, version) REFERENCES radiology.reports (order_id, version)
);

DO $$
DECLARE
    s text;
BEGIN
    FOREACH s IN ARRAY ARRAY['laboratory', 'radiology'] LOOP
        EXECUTE format('CREATE TRIGGER escalations_no_change BEFORE UPDATE OR DELETE ON %I.escalations FOR EACH ROW EXECUTE FUNCTION %I.refuse_change()', s, s);
        IF EXISTS (SELECT 1 FROM pg_roles WHERE rolname = 'afya_m_' || s) THEN
            EXECUTE format('REVOKE UPDATE, DELETE, TRUNCATE ON %I.escalations FROM %I', s, 'afya_m_' || s);
        END IF;
    END LOOP;
END $$;
