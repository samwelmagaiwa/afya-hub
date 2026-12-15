-- Phase 5, slice B: refunds, disputes, provider statements and the reconciliation exceptions queue, plus the sandbox
-- provider's books for them. Threat model: docs/security/PHASE5B_THREAT_MODEL.md. Whole Tanzanian shillings (bigint).

CREATE TABLE payments.refunds (
    id                        uuid        PRIMARY KEY,
    intent_id                 uuid        NOT NULL REFERENCES payments.payment_intents (id),
    amount                    bigint      NOT NULL,
    currency                  char(3)     NOT NULL,
    reason                    varchar(30) NOT NULL,
    source                    varchar(10) NOT NULL,
    status                    varchar(12) NOT NULL,
    requested_by              uuid,
    decided_by                uuid,
    note                      varchar(200),
    decision_note             varchar(200),
    merchant_refund_reference varchar(40) NOT NULL UNIQUE,
    provider_refund_reference varchar(64),
    created_at                timestamptz NOT NULL,
    updated_at                timestamptz NOT NULL,
    decided_at                timestamptz,
    submitted_at              timestamptz,
    settled_at                timestamptz,
    statement_matched_at      timestamptz,
    CONSTRAINT refunds_status_ck CHECK (status IN ('REQUESTED', 'APPROVED', 'SUBMITTED', 'SUCCEEDED', 'FAILED', 'REJECTED')),
    CONSTRAINT refunds_source_ck CHECK (source IN ('MANUAL', 'AUTOMATIC')),
    CONSTRAINT refunds_reason_ck CHECK (reason IN ('APPOINTMENT_CANCELLED', 'APPOINTMENT_NOT_PAYABLE', 'SERVICE_ISSUE',
        'DUPLICATE_PAYMENT', 'GOODWILL', 'OTHER')),
    CONSTRAINT refunds_currency_ck CHECK (currency = 'TZS'),
    CONSTRAINT refunds_amount_ck CHECK (amount > 0 AND amount <= 10000000),
    -- A manual refund always has a requester; an automatic one never does.
    CONSTRAINT refunds_requester_ck CHECK ((source = 'MANUAL') = (requested_by IS NOT NULL)),
    -- Nobody approves their own request.
    CONSTRAINT refunds_four_eyes_ck CHECK (decided_by IS NULL OR requested_by IS NULL OR decided_by <> requested_by),
    -- A manual refund past the request has a decider.
    CONSTRAINT refunds_decided_ck CHECK (source = 'AUTOMATIC' OR status = 'REQUESTED' OR decided_by IS NOT NULL),
    CONSTRAINT refunds_submitted_ck CHECK (status NOT IN ('SUBMITTED', 'SUCCEEDED') OR provider_refund_reference IS NOT NULL),
    CONSTRAINT refunds_settled_ck CHECK ((status = 'SUCCEEDED') = (settled_at IS NOT NULL))
);
CREATE INDEX refunds_by_intent ON payments.refunds (intent_id, created_at);
CREATE INDEX refunds_queue ON payments.refunds (created_at) WHERE status = 'REQUESTED';
CREATE UNIQUE INDEX refunds_provider_ref ON payments.refunds (provider_refund_reference) WHERE provider_refund_reference IS NOT NULL;
CREATE INDEX refunds_unmatched ON payments.refunds (settled_at) WHERE status = 'SUCCEEDED' AND statement_matched_at IS NULL;

-- Defence in depth: whatever the application does, refunds that are requested, approved, submitted or done never add up to
-- more than was paid. (The application also locks the payment row so parallel requests take turns.)
CREATE FUNCTION payments.check_refund_total() RETURNS trigger
    LANGUAGE plpgsql AS $$
DECLARE
    paid   bigint;
    active bigint;
BEGIN
    SELECT total_amount INTO paid FROM payments.payment_intents WHERE id = NEW.intent_id;
    SELECT COALESCE(sum(amount), 0) INTO active FROM payments.refunds
     WHERE intent_id = NEW.intent_id AND status IN ('REQUESTED', 'APPROVED', 'SUBMITTED', 'SUCCEEDED');
    IF active > paid THEN
        RAISE EXCEPTION 'refunds of payment % exceed the amount paid', NEW.intent_id USING ERRCODE = 'check_violation';
    END IF;
    RETURN NULL;
END $$;

CREATE CONSTRAINT TRIGGER refunds_within_payment
    AFTER INSERT OR UPDATE ON payments.refunds
    DEFERRABLE INITIALLY DEFERRED
    FOR EACH ROW EXECUTE FUNCTION payments.check_refund_total();

CREATE TABLE payments.refund_status_history (
    id          bigserial   PRIMARY KEY,
    refund_id   uuid        NOT NULL REFERENCES payments.refunds (id),
    from_status varchar(12),
    to_status   varchar(12) NOT NULL,
    actor_kind  varchar(20) NOT NULL CHECK (actor_kind IN ('STAFF', 'SYSTEM', 'PROVIDER_CALLBACK')),
    reason      varchar(40),
    at          timestamptz NOT NULL
);
CREATE INDEX refund_status_history_idx ON payments.refund_status_history (refund_id, id);
CREATE TRIGGER refund_status_history_no_change
    BEFORE UPDATE OR DELETE ON payments.refund_status_history
    FOR EACH ROW EXECUTE FUNCTION payments.refuse_change();

CREATE TABLE payments.disputes (
    id                  uuid        PRIMARY KEY,
    intent_id           uuid        NOT NULL REFERENCES payments.payment_intents (id),
    provider            varchar(20) NOT NULL,
    provider_dispute_id varchar(64) NOT NULL,
    amount              bigint      NOT NULL,
    currency            char(3)     NOT NULL,
    status              varchar(8)  NOT NULL,
    opened_at           timestamptz NOT NULL,
    closed_at           timestamptz,
    updated_at          timestamptz NOT NULL,
    statement_matched_at timestamptz,
    CONSTRAINT disputes_once UNIQUE (provider, provider_dispute_id),
    CONSTRAINT disputes_status_ck CHECK (status IN ('OPEN', 'WON', 'LOST')),
    CONSTRAINT disputes_currency_ck CHECK (currency = 'TZS'),
    CONSTRAINT disputes_amount_ck CHECK (amount > 0 AND amount <= 10000000),
    CONSTRAINT disputes_closed_ck CHECK ((status = 'OPEN') = (closed_at IS NULL))
);
CREATE INDEX disputes_by_intent ON payments.disputes (intent_id);
CREATE INDEX disputes_open ON payments.disputes (opened_at) WHERE status = 'OPEN';

-- The ledger learns where a posting came from, and one more account for lost disputes.
ALTER TABLE payments.ledger_entries
    ADD COLUMN refund_id  uuid REFERENCES payments.refunds (id),
    ADD COLUMN dispute_id uuid REFERENCES payments.disputes (id);
ALTER TABLE payments.ledger_entries DROP CONSTRAINT ledger_account_ck;
ALTER TABLE payments.ledger_entries ADD CONSTRAINT ledger_account_ck
    CHECK (account_code IN ('GATEWAY_RECEIVABLE', 'PAYABLE_PROVIDER', 'PLATFORM_REVENUE', 'DISPUTE_LOSSES'));
ALTER TABLE payments.ledger_entries ADD CONSTRAINT ledger_one_source_ck CHECK (refund_id IS NULL OR dispute_id IS NULL);
DROP INDEX payments.ledger_one_posting_per_intent;
-- Each source is posted once: the payment, each refund and each dispute.
CREATE UNIQUE INDEX ledger_one_posting_per_intent ON payments.ledger_entries (intent_id, account_code, debit, credit)
    WHERE refund_id IS NULL AND dispute_id IS NULL;
CREATE UNIQUE INDEX ledger_one_posting_per_refund ON payments.ledger_entries (refund_id, account_code, debit, credit)
    WHERE refund_id IS NOT NULL;
CREATE UNIQUE INDEX ledger_one_posting_per_dispute ON payments.ledger_entries (dispute_id, account_code, debit, credit)
    WHERE dispute_id IS NOT NULL;

ALTER TABLE payments.payment_intents ADD COLUMN statement_matched_at timestamptz;
CREATE INDEX payment_intents_unmatched ON payments.payment_intents (settled_at) WHERE status = 'SUCCEEDED' AND statement_matched_at IS NULL;

-- The provider's daily statement as it was pulled, kept as it arrived (append-only).
CREATE TABLE payments.provider_statements (
    id             uuid        PRIMARY KEY,
    provider       varchar(20) NOT NULL,
    statement_date date        NOT NULL,
    fetched_at     timestamptz NOT NULL,
    line_count     integer     NOT NULL CHECK (line_count >= 0),
    CONSTRAINT provider_statements_once UNIQUE (provider, statement_date)
);
CREATE TABLE payments.statement_lines (
    id                 bigserial   PRIMARY KEY,
    statement_id       uuid        NOT NULL REFERENCES payments.provider_statements (id),
    kind               varchar(10) NOT NULL CHECK (kind IN ('CHARGE', 'REFUND', 'CHARGEBACK')),
    provider_reference varchar(64) NOT NULL,
    amount             bigint      NOT NULL CHECK (amount > 0),
    currency           char(3)     NOT NULL,
    occurred_at        timestamptz NOT NULL,
    CONSTRAINT statement_lines_once UNIQUE (statement_id, kind, provider_reference)
);
CREATE TRIGGER provider_statements_no_change
    BEFORE UPDATE OR DELETE ON payments.provider_statements
    FOR EACH ROW EXECUTE FUNCTION payments.refuse_change();
CREATE TRIGGER statement_lines_no_change
    BEFORE UPDATE OR DELETE ON payments.statement_lines
    FOR EACH ROW EXECUTE FUNCTION payments.refuse_change();

-- Differences between the statement and our books. A person resolves them; nothing here moves money.
CREATE TABLE payments.reconciliation_exceptions (
    id                 uuid        PRIMARY KEY,
    provider           varchar(20) NOT NULL,
    statement_date     date        NOT NULL,
    kind               varchar(24) NOT NULL,
    item_kind          varchar(10) NOT NULL,
    provider_reference varchar(64) NOT NULL,
    intent_id          uuid REFERENCES payments.payment_intents (id),
    expected_amount    bigint,
    actual_amount      bigint,
    status             varchar(8)  NOT NULL DEFAULT 'OPEN',
    resolved_by        uuid,
    resolution_note    varchar(200),
    created_at         timestamptz NOT NULL,
    resolved_at        timestamptz,
    CONSTRAINT reconciliation_exceptions_once UNIQUE (provider, kind, item_kind, provider_reference),
    CONSTRAINT reconciliation_exceptions_kind_ck CHECK (kind IN ('UNKNOWN_AT_PLATFORM', 'AMOUNT_MISMATCH', 'STATE_MISMATCH',
        'MISSING_AT_PROVIDER')),
    CONSTRAINT reconciliation_exceptions_item_ck CHECK (item_kind IN ('CHARGE', 'REFUND', 'CHARGEBACK')),
    CONSTRAINT reconciliation_exceptions_status_ck CHECK (status IN ('OPEN', 'RESOLVED')),
    CONSTRAINT reconciliation_exceptions_resolved_ck CHECK ((status = 'RESOLVED') = (resolved_by IS NOT NULL AND resolved_at IS NOT NULL
        AND resolution_note IS NOT NULL))
);
CREATE INDEX reconciliation_exceptions_open ON payments.reconciliation_exceptions (created_at) WHERE status = 'OPEN';

-- The sandbox provider's books (development and tests only; empty wherever the sandbox is off).
ALTER TABLE payments.sandbox_charges ADD COLUMN settled_at timestamptz;
CREATE TABLE payments.sandbox_refunds (
    provider_refund_reference varchar(64) PRIMARY KEY,
    merchant_refund_reference varchar(40) NOT NULL UNIQUE,
    provider_reference        varchar(64) NOT NULL,
    amount                    bigint      NOT NULL,
    currency                  char(3)     NOT NULL,
    state                     varchar(12) NOT NULL DEFAULT 'PENDING' CHECK (state IN ('PENDING', 'SUCCEEDED', 'FAILED')),
    created_at                timestamptz NOT NULL,
    settled_at                timestamptz
);
CREATE TABLE payments.sandbox_disputes (
    provider_dispute_id varchar(64) PRIMARY KEY,
    provider_reference  varchar(64) NOT NULL,
    amount              bigint      NOT NULL,
    currency            char(3)     NOT NULL,
    state               varchar(8)  NOT NULL DEFAULT 'OPEN' CHECK (state IN ('OPEN', 'WON', 'LOST')),
    opened_at           timestamptz NOT NULL,
    closed_at           timestamptz
);

DO $$
BEGIN
    IF EXISTS (SELECT 1 FROM pg_roles WHERE rolname = 'afya_m_payments') THEN
        REVOKE UPDATE, DELETE, TRUNCATE ON payments.refund_status_history FROM afya_m_payments;
        REVOKE UPDATE, DELETE, TRUNCATE ON payments.provider_statements FROM afya_m_payments;
        REVOKE UPDATE, DELETE, TRUNCATE ON payments.statement_lines FROM afya_m_payments;
        REVOKE DELETE, TRUNCATE ON payments.refunds FROM afya_m_payments;
        REVOKE DELETE, TRUNCATE ON payments.disputes FROM afya_m_payments;
        REVOKE DELETE, TRUNCATE ON payments.reconciliation_exceptions FROM afya_m_payments;
    END IF;
END $$;
