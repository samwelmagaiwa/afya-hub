-- Phase 5, slice C: payouts to professionals (docs/security/PHASE5C_THREAT_MODEL.md).
-- A destination (encrypted), withdrawal requests with a two-person approval, the posting that books them, the
-- payout line on the provider statement, and a small outbox for notifications.

-- When the visit was completed, copied once from the appointment module. The hold before money is payable counts from here.
ALTER TABLE payments.payment_intents ADD COLUMN service_completed_at timestamptz;
CREATE INDEX payment_intents_completed ON payments.payment_intents (service_completed_at) WHERE service_completed_at IS NOT NULL;

-- One payout destination per professional: the active one, and at most one change waiting for its delay to pass.
CREATE TABLE payments.payout_accounts (
    professional_id      uuid        PRIMARY KEY,
    user_id              uuid        NOT NULL,           -- the professional's account, who is told of every change
    active_cipher        text,
    active_mask          varchar(16),
    active_blind         char(64),
    active_version       integer     NOT NULL DEFAULT 0,
    active_since         timestamptz,
    pending_cipher       text,
    pending_mask         varchar(16),
    pending_blind        char(64),
    pending_effective_at timestamptz,
    created_at           timestamptz NOT NULL,
    updated_at           timestamptz NOT NULL,
    CONSTRAINT payout_accounts_active_ck CHECK ((active_cipher IS NULL) = (active_mask IS NULL)
        AND (active_cipher IS NULL) = (active_blind IS NULL) AND (active_cipher IS NULL) = (active_since IS NULL)),
    CONSTRAINT payout_accounts_pending_ck CHECK ((pending_cipher IS NULL) = (pending_mask IS NULL)
        AND (pending_cipher IS NULL) = (pending_blind IS NULL) AND (pending_cipher IS NULL) = (pending_effective_at IS NULL))
);
-- One number, one professional: it cannot collect from several accounts.
CREATE UNIQUE INDEX payout_accounts_one_owner ON payments.payout_accounts (active_blind) WHERE active_blind IS NOT NULL;
CREATE INDEX payout_accounts_pending ON payments.payout_accounts (pending_effective_at) WHERE pending_cipher IS NOT NULL;

CREATE TABLE payments.payouts (
    id                       uuid        PRIMARY KEY,
    professional_id          uuid        NOT NULL REFERENCES payments.payout_accounts (professional_id),
    requested_by             uuid        NOT NULL,        -- the professional's account
    amount                   bigint      NOT NULL,
    currency                 char(3)     NOT NULL DEFAULT 'TZS',
    status                   varchar(10) NOT NULL,
    destination_version      integer     NOT NULL,
    destination_mask         varchar(16) NOT NULL,
    merchant_payout_reference varchar(40) NOT NULL UNIQUE,
    provider                 varchar(20),
    provider_payout_reference varchar(64),
    reviewed_by              uuid,
    review_note              varchar(200),
    reviewed_at              timestamptz,
    decided_by               uuid,
    decision_note            varchar(200),
    decided_at               timestamptz,
    created_at               timestamptz NOT NULL,
    updated_at               timestamptz NOT NULL,
    submitted_at             timestamptz,
    settled_at               timestamptz,
    statement_matched_at     timestamptz,
    CONSTRAINT payouts_status_ck CHECK (status IN ('REQUESTED', 'REVIEWED', 'APPROVED', 'SUBMITTED', 'SUCCEEDED', 'FAILED',
        'REJECTED', 'CANCELLED')),
    CONSTRAINT payouts_currency_ck CHECK (currency = 'TZS'),
    CONSTRAINT payouts_amount_ck CHECK (amount >= 1 AND amount <= 10000000),
    -- Two different staff, and neither is the professional.
    CONSTRAINT payouts_four_eyes_ck CHECK (reviewed_by IS NULL OR decided_by IS NULL OR reviewed_by <> decided_by),
    CONSTRAINT payouts_staff_not_owner_ck CHECK ((reviewed_by IS NULL OR reviewed_by <> requested_by)
        AND (decided_by IS NULL OR decided_by <> requested_by)),
    CONSTRAINT payouts_approved_ck CHECK (status NOT IN ('APPROVED', 'SUBMITTED', 'SUCCEEDED')
        OR (reviewed_by IS NOT NULL AND decided_by IS NOT NULL)),
    CONSTRAINT payouts_reviewed_ck CHECK (status <> 'REVIEWED' OR reviewed_by IS NOT NULL),
    CONSTRAINT payouts_submitted_ck CHECK (status NOT IN ('SUBMITTED', 'SUCCEEDED')
        OR (provider_payout_reference IS NOT NULL AND provider IS NOT NULL)),
    CONSTRAINT payouts_settled_ck CHECK ((status IN ('SUCCEEDED', 'FAILED')) = (settled_at IS NOT NULL) OR status IN ('REJECTED', 'CANCELLED'))
);
CREATE UNIQUE INDEX payouts_provider_ref ON payments.payouts (provider, provider_payout_reference) WHERE provider_payout_reference IS NOT NULL;
-- One open payout per professional: the backstop behind the lock taken while the balance is checked.
CREATE UNIQUE INDEX payouts_one_open ON payments.payouts (professional_id)
    WHERE status IN ('REQUESTED', 'REVIEWED', 'APPROVED', 'SUBMITTED');
CREATE INDEX payouts_by_professional ON payments.payouts (professional_id, created_at DESC);
CREATE INDEX payouts_queue ON payments.payouts (created_at) WHERE status IN ('REQUESTED', 'REVIEWED');
CREATE INDEX payouts_unmatched ON payments.payouts (settled_at) WHERE status = 'SUCCEEDED' AND statement_matched_at IS NULL;

CREATE TABLE payments.payout_status_history (
    id         bigserial   PRIMARY KEY,
    payout_id  uuid        NOT NULL REFERENCES payments.payouts (id),
    from_status varchar(10),
    to_status  varchar(10) NOT NULL,
    actor_kind varchar(20) NOT NULL,
    reason     varchar(40),
    at         timestamptz NOT NULL
);
CREATE INDEX payout_status_history_idx ON payments.payout_status_history (payout_id, id);
CREATE TRIGGER payout_status_history_no_change
    BEFORE UPDATE OR DELETE ON payments.payout_status_history
    FOR EACH ROW EXECUTE FUNCTION payments.refuse_change();

-- The ledger: a payout posting belongs to a payout, not to a payment.
ALTER TABLE payments.ledger_entries ALTER COLUMN intent_id DROP NOT NULL;
ALTER TABLE payments.ledger_entries ADD COLUMN payout_id uuid REFERENCES payments.payouts (id);
ALTER TABLE payments.ledger_entries ADD CONSTRAINT ledger_payout_source_ck
    CHECK ((intent_id IS NOT NULL) <> (payout_id IS NOT NULL) AND (payout_id IS NULL OR (refund_id IS NULL AND dispute_id IS NULL)));
CREATE INDEX ledger_by_payout ON payments.ledger_entries (payout_id) WHERE payout_id IS NOT NULL;
CREATE UNIQUE INDEX ledger_one_posting_per_payout ON payments.ledger_entries (payout_id, account_code, debit, credit)
    WHERE payout_id IS NOT NULL;

-- Payout lines on the provider statement, and exceptions about them.
ALTER TABLE payments.statement_lines DROP CONSTRAINT statement_lines_kind_check;
ALTER TABLE payments.statement_lines ADD CONSTRAINT statement_lines_kind_check
    CHECK (kind IN ('CHARGE', 'REFUND', 'CHARGEBACK', 'PAYOUT'));
ALTER TABLE payments.reconciliation_exceptions DROP CONSTRAINT reconciliation_exceptions_item_ck;
ALTER TABLE payments.reconciliation_exceptions ADD CONSTRAINT reconciliation_exceptions_item_ck
    CHECK (item_kind IN ('CHARGE', 'REFUND', 'CHARGEBACK', 'PAYOUT'));

-- Notifications about payouts wait here until the relay hands them to the notifications module (at least once).
CREATE TABLE payments.notification_outbox (
    id                bigserial   PRIMARY KEY,
    kind              varchar(40) NOT NULL,
    recipient_user_id uuid        NOT NULL,
    subject_id        uuid        NOT NULL,
    created_at        timestamptz NOT NULL,
    sent_at           timestamptz,
    attempts          integer     NOT NULL DEFAULT 0
);
CREATE INDEX notification_outbox_pending ON payments.notification_outbox (id) WHERE sent_at IS NULL;

-- The sandbox provider's payout books (development and tests only). Only the masked destination is kept.
CREATE TABLE payments.sandbox_payouts (
    provider_payout_reference varchar(64) PRIMARY KEY,
    merchant_payout_reference varchar(40) NOT NULL UNIQUE,
    destination_mask          varchar(16) NOT NULL,
    amount                    bigint      NOT NULL,
    currency                  char(3)     NOT NULL,
    state                     varchar(12) NOT NULL DEFAULT 'PENDING' CHECK (state IN ('PENDING', 'SUCCEEDED', 'FAILED')),
    created_at                timestamptz NOT NULL,
    settled_at                timestamptz
);

DO $$
BEGIN
    IF EXISTS (SELECT 1 FROM pg_roles WHERE rolname = 'afya_m_payments') THEN
        REVOKE UPDATE, DELETE, TRUNCATE ON payments.payout_status_history FROM afya_m_payments;
        REVOKE DELETE, TRUNCATE ON payments.payouts FROM afya_m_payments;
        REVOKE DELETE, TRUNCATE ON payments.payout_accounts FROM afya_m_payments;
    END IF;
END $$;
