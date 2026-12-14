-- In-app notification inbox (Phase 3; docs/security/PHASE3B_THREAT_MODEL.md D1 to D3).
-- An entry says what happened and which thing it is about, and nothing else: no name, time, address or clinical word.

CREATE TABLE notifications.inbox (
    id           uuid        PRIMARY KEY,
    user_id      uuid        NOT NULL,
    kind         varchar(40) NOT NULL,
    subject_type varchar(24) NOT NULL,
    subject_id   uuid        NOT NULL,
    source       varchar(24) NOT NULL,       -- the module whose outbox produced it
    source_id    bigint      NOT NULL,       -- that outbox row, so a repeated delivery changes nothing
    created_at   timestamptz NOT NULL,
    read_at      timestamptz,
    CONSTRAINT inbox_source_once UNIQUE (source, source_id),
    CONSTRAINT inbox_kind_ck CHECK (kind ~ '^[A-Z][A-Z_]{2,39}$'),
    CONSTRAINT inbox_subject_type_ck CHECK (subject_type ~ '^[A-Z][A-Z_]{2,23}$')
);
CREATE INDEX inbox_by_user ON notifications.inbox (user_id, created_at DESC, id);
CREATE INDEX inbox_unread ON notifications.inbox (user_id) WHERE read_at IS NULL;
CREATE INDEX inbox_by_age ON notifications.inbox (created_at);
