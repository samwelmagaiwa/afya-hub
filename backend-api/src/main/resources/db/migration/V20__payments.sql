-- Phase 5, slice A: payment intents, status history, webhook events, the double-entry ledger, and the sandbox provider's books.
-- Threat model: docs/security/PHASE5A_THREAT_MODEL.md. Money is whole Tanzanian shillings (bigint), never fractions.

CREATE SEQUENCE payments.invoice_seq;

CREATE TABLE payments.payment_intents (
    id                  uuid        PRIMARY KEY,
    appointment_id      uuid        NOT NULL,
    payer_user_id       uuid        NOT NULL,
    patient_id          uuid        NOT NULL,
    professional_id     uuid        NOT NULL,
    provider            varchar(20) NOT NULL,
    merchant_reference  varchar(40) NOT NULL UNIQUE,
    provider_reference  varchar(64),
    invoice_number      varchar(24) NOT NULL UNIQUE,
    service_amount      bigint      NOT NULL,
    travel_amount       bigint      NOT NULL,
    consumables_amount  bigint      NOT NULL,
    platform_fee_amount bigint      NOT NULL DEFAULT 0,
    tax_amount          bigint      NOT NULL DEFAULT 0,
    total_amount        bigint      NOT NULL,
    currency            char(3)     NOT NULL,
    status              varchar(12) NOT NULL,
    follow_up           varchar(20),
    created_at          timestamptz NOT NULL,
    updated_at          timestamptz NOT NULL,
    expires_at          timestamptz NOT NULL,
    settled_at          timestamptz,
    reconciled_at       timestamptz,
    CONSTRAINT payment_intents_status_ck CHECK (status IN ('INITIATED', 'PENDING', 'SUCCEEDED', 'FAILED', 'EXPIRED')),
    CONSTRAINT payment_intents_follow_up_ck CHECK (follow_up IS NULL OR follow_up IN ('REFUND_REQUIRED')),
    CONSTRAINT payment_intents_currency_ck CHECK (currency = 'TZS'),
    CONSTRAINT payment_intents_amounts_ck CHECK (service_amount >= 0 AND travel_amount >= 0 AND consumables_amount >= 0
        AND platform_fee_amount >= 0 AND tax_amount >= 0 AND total_amount > 0 AND total_amount <= 10000000
        AND total_amount = service_amount + travel_amount + consumables_amount + platform_fee_amount + tax_amount),
    CONSTRAINT payment_intents_settled_ck CHECK ((status = 'SUCCEEDED') = (settled_at IS NOT NULL))
);

-- One charge at a time for an appointment, and only ever one success.
CREATE UNIQUE INDEX payment_intents_one_live ON payments.payment_intents (appointment_id) WHERE status IN ('INITIATED', 'PENDING');
CREATE UNIQUE INDEX payment_intents_one_success ON payments.payment_intents (appointment_id) WHERE status = 'SUCCEEDED';
CREATE UNIQUE INDEX payment_intents_provider_ref ON payments.payment_intents (provider, provider_reference)
    WHERE provider_reference IS NOT NULL;
CREATE INDEX payment_intents_by_payer ON payments.payment_intents (payer_user_id, created_at DESC);
CREATE INDEX payment_intents_sweep ON payments.payment_intents (expires_at) WHERE status IN ('INITIATED', 'PENDING');
CREATE INDEX payment_intents_reconcile ON payments.payment_intents (reconciled_at NULLS FIRST) WHERE status = 'SUCCEEDED' AND follow_up IS NULL;

CREATE TABLE payments.payment_status_history (
    id          bigserial   PRIMARY KEY,
    payment_id  uuid        NOT NULL REFERENCES payments.payment_intents (id),
    from_status varchar(12),
    to_status   varchar(12) NOT NULL,
    actor_kind  varchar(20) NOT NULL CHECK (actor_kind IN ('PAYER', 'PROVIDER_CALLBACK', 'SYSTEM')),
    reason      varchar(40),
    at          timestamptz NOT NULL
);
CREATE INDEX payment_status_history_idx ON payments.payment_status_history (payment_id, id);

-- Every callback the provider sent, once per provider event id. A repeat is acknowledged and does nothing.
-- Only the reference, the claimed status and amounts are kept: no payload, no personal data.
CREATE TABLE payments.webhook_events (
    id                 bigserial   PRIMARY KEY,
    provider           varchar(20) NOT NULL,
    event_id           varchar(64) NOT NULL,
    merchant_reference varchar(40),
    claimed_status     varchar(12),
    outcome            varchar(16) NOT NULL DEFAULT 'RECEIVED',
    received_at        timestamptz NOT NULL,
    processed_at       timestamptz,
    CONSTRAINT webhook_events_outcome_ck CHECK (outcome IN ('RECEIVED', 'PROCESSED', 'IGNORED', 'REJECTED')),
    CONSTRAINT webhook_events_once UNIQUE (provider, event_id)
);

-- Double entry: each posting is a set of lines whose debits equal its credits. Append-only.
CREATE TABLE payments.ledger_entries (
    id           bigserial   PRIMARY KEY,
    posting_id   uuid        NOT NULL,
    intent_id    uuid        NOT NULL REFERENCES payments.payment_intents (id),
    account_code varchar(24) NOT NULL,
    owner_ref    uuid,
    debit        bigint      NOT NULL DEFAULT 0,
    credit       bigint      NOT NULL DEFAULT 0,
    currency     char(3)     NOT NULL,
    posted_at    timestamptz NOT NULL,
    CONSTRAINT ledger_account_ck CHECK (account_code IN ('GATEWAY_RECEIVABLE', 'PAYABLE_PROVIDER', 'PLATFORM_REVENUE')),
    CONSTRAINT ledger_currency_ck CHECK (currency = 'TZS'),
    CONSTRAINT ledger_one_side_ck CHECK (debit >= 0 AND credit >= 0 AND ((debit = 0) <> (credit = 0)))
);
CREATE INDEX ledger_by_posting ON payments.ledger_entries (posting_id);
CREATE INDEX ledger_by_intent ON payments.ledger_entries (intent_id);
-- A payment is posted once.
CREATE UNIQUE INDEX ledger_one_posting_per_intent ON payments.ledger_entries (intent_id, account_code, debit, credit);

CREATE FUNCTION payments.check_posting_balanced() RETURNS trigger
    LANGUAGE plpgsql AS $$
DECLARE
    total_debit  bigint;
    total_credit bigint;
BEGIN
    SELECT COALESCE(sum(debit), 0), COALESCE(sum(credit), 0) INTO total_debit, total_credit
      FROM payments.ledger_entries WHERE posting_id = NEW.posting_id;
    IF total_debit <> total_credit THEN
        RAISE EXCEPTION 'ledger posting % is not balanced', NEW.posting_id USING ERRCODE = 'check_violation';
    END IF;
    RETURN NULL;
END $$;

-- Checked when the transaction commits, so all lines of a posting can be inserted first.
CREATE CONSTRAINT TRIGGER ledger_balanced
    AFTER INSERT ON payments.ledger_entries
    DEFERRABLE INITIALLY DEFERRED
    FOR EACH ROW EXECUTE FUNCTION payments.check_posting_balanced();

CREATE FUNCTION payments.refuse_change() RETURNS trigger
    LANGUAGE plpgsql AS $$
BEGIN
    RAISE EXCEPTION '% is append-only', TG_TABLE_NAME USING ERRCODE = 'insufficient_privilege';
END $$;

CREATE TRIGGER ledger_entries_no_change
    BEFORE UPDATE OR DELETE ON payments.ledger_entries
    FOR EACH ROW EXECUTE FUNCTION payments.refuse_change();

CREATE TRIGGER payment_status_history_no_change
    BEFORE UPDATE OR DELETE ON payments.payment_status_history
    FOR EACH ROW EXECUTE FUNCTION payments.refuse_change();

CREATE TABLE payments.idempotency_keys (
    user_id      uuid        NOT NULL,
    idem_key     varchar(64) NOT NULL,
    request_hash char(64)    NOT NULL,
    resource_id  uuid        NOT NULL,
    created_at   timestamptz NOT NULL,
    PRIMARY KEY (user_id, idem_key)
);

-- The sandbox provider's own books (development and tests only; empty in production, where the sandbox is off).
CREATE TABLE payments.sandbox_charges (
    provider_reference varchar(64) PRIMARY KEY,
    merchant_reference varchar(40) NOT NULL,
    amount             bigint      NOT NULL,
    currency           char(3)     NOT NULL,
    state              varchar(12) NOT NULL DEFAULT 'PENDING' CHECK (state IN ('PENDING', 'SUCCEEDED', 'FAILED')),
    created_at         timestamptz NOT NULL
);

DO $$
BEGIN
    IF EXISTS (SELECT 1 FROM pg_roles WHERE rolname = 'afya_m_payments') THEN
        REVOKE UPDATE, DELETE, TRUNCATE ON payments.ledger_entries FROM afya_m_payments;
        REVOKE UPDATE, DELETE, TRUNCATE ON payments.payment_status_history FROM afya_m_payments;
        REVOKE DELETE, TRUNCATE ON payments.payment_intents FROM afya_m_payments;
        REVOKE DELETE, TRUNCATE ON payments.webhook_events FROM afya_m_payments;
    END IF;
END $$;
