-- Phase 4 slice B: nursing procedure catalogue and procedure records (threat model: docs/security/PHASE4B_THREAT_MODEL.md).
-- Nothing here refers to another module's tables: encounter, professional and user are ids only.

CREATE TABLE nursing.procedure_definitions (
    id                       uuid PRIMARY KEY,
    code                     varchar(40)  NOT NULL CHECK (code ~ '^[A-Z][A-Z0-9_]{2,39}$'),
    version                  integer      NOT NULL CHECK (version >= 1),
    status                   varchar(10)  NOT NULL CHECK (status IN ('DRAFT', 'PUBLISHED', 'RETIRED')),
    name                     varchar(120) NOT NULL,
    summary                  varchar(500) NOT NULL,
    authorized_professions   text[]       NOT NULL DEFAULT '{}' CHECK (authorized_professions <@ ARRAY['NURSE', 'MIDWIFE']::text[]),
    location_modes           text[]       NOT NULL DEFAULT '{}' CHECK (location_modes <@ ARRAY['FACILITY', 'HOME_VISIT']::text[]),
    expected_minutes         integer      NOT NULL CHECK (expected_minutes BETWEEN 5 AND 240),
    requires_prescription    boolean      NOT NULL,
    requires_referral        boolean      NOT NULL,
    prerequisites            text         NOT NULL DEFAULT '',
    exclusion_criteria       text         NOT NULL DEFAULT '',
    escalation_instructions  text         NOT NULL DEFAULT '',
    infection_prevention     text         NOT NULL DEFAULT '',
    waste_disposal           text         NOT NULL DEFAULT '',
    post_procedure_instructions text      NOT NULL DEFAULT '',
    documentation_template   text         NOT NULL DEFAULT '',
    author_user_id           uuid         NOT NULL,
    approved_by_user_id      uuid,
    created_at               timestamptz  NOT NULL,
    updated_at               timestamptz  NOT NULL,
    published_at             timestamptz,
    retired_at               timestamptz,
    CONSTRAINT procedure_code_version_uk UNIQUE (code, version),
    -- Two people: whoever publishes is not whoever wrote it, and what is published is complete.
    CONSTRAINT procedure_two_person_ck CHECK (status = 'DRAFT'
        OR (approved_by_user_id IS NOT NULL AND approved_by_user_id <> author_user_id)),
    CONSTRAINT procedure_complete_ck CHECK (status = 'DRAFT'
        OR (cardinality(authorized_professions) >= 1 AND cardinality(location_modes) >= 1
            AND length(trim(escalation_instructions)) > 0 AND length(trim(infection_prevention)) > 0
            AND length(trim(waste_disposal)) > 0 AND length(trim(post_procedure_instructions)) > 0))
);

CREATE UNIQUE INDEX procedure_one_published_per_code ON nursing.procedure_definitions (code) WHERE status = 'PUBLISHED';
CREATE UNIQUE INDEX procedure_one_draft_per_code ON nursing.procedure_definitions (code) WHERE status = 'DRAFT';

CREATE TABLE nursing.procedure_items (
    definition_id uuid         NOT NULL REFERENCES nursing.procedure_definitions (id),
    position      smallint     NOT NULL CHECK (position >= 0),
    name          varchar(120) NOT NULL,
    kind          varchar(12)  NOT NULL CHECK (kind IN ('EQUIPMENT', 'CONSUMABLE', 'MEDICATION')),
    responsible   varchar(10)  NOT NULL CHECK (responsible IN ('PROVIDER', 'PATIENT', 'FACILITY')),
    note          varchar(300) NOT NULL DEFAULT '',
    PRIMARY KEY (definition_id, position)
);

-- A published definition never changes: only its status moves (PUBLISHED to RETIRED), and only in that direction.
CREATE FUNCTION nursing.guard_definition() RETURNS trigger
    LANGUAGE plpgsql AS $$
BEGIN
    IF TG_OP = 'DELETE' THEN
        IF OLD.status <> 'DRAFT' THEN
            RAISE EXCEPTION 'a published procedure definition cannot be deleted' USING ERRCODE = 'insufficient_privilege';
        END IF;
        RETURN OLD;
    END IF;
    IF OLD.status <> 'DRAFT' THEN
        IF (OLD.code, OLD.version, OLD.name, OLD.summary, OLD.authorized_professions, OLD.location_modes, OLD.expected_minutes,
            OLD.requires_prescription, OLD.requires_referral, OLD.prerequisites, OLD.exclusion_criteria,
            OLD.escalation_instructions, OLD.infection_prevention, OLD.waste_disposal, OLD.post_procedure_instructions,
            OLD.documentation_template, OLD.author_user_id, OLD.approved_by_user_id, OLD.created_at, OLD.published_at)
           IS DISTINCT FROM
           (NEW.code, NEW.version, NEW.name, NEW.summary, NEW.authorized_professions, NEW.location_modes, NEW.expected_minutes,
            NEW.requires_prescription, NEW.requires_referral, NEW.prerequisites, NEW.exclusion_criteria,
            NEW.escalation_instructions, NEW.infection_prevention, NEW.waste_disposal, NEW.post_procedure_instructions,
            NEW.documentation_template, NEW.author_user_id, NEW.approved_by_user_id, NEW.created_at, NEW.published_at) THEN
            RAISE EXCEPTION 'a published procedure definition cannot be changed' USING ERRCODE = 'insufficient_privilege';
        END IF;
        IF NEW.status <> OLD.status AND NOT (OLD.status = 'PUBLISHED' AND NEW.status = 'RETIRED') THEN
            RAISE EXCEPTION 'a procedure definition status only moves from published to retired' USING ERRCODE = 'insufficient_privilege';
        END IF;
    END IF;
    RETURN NEW;
END $$;

CREATE TRIGGER procedure_definitions_guard
    BEFORE UPDATE OR DELETE ON nursing.procedure_definitions
    FOR EACH ROW EXECUTE FUNCTION nursing.guard_definition();

-- Items follow their definition: they can be written only while it is a draft.
CREATE FUNCTION nursing.guard_items() RETURNS trigger
    LANGUAGE plpgsql AS $$
DECLARE
    parent_status varchar(10);
    parent uuid;
BEGIN
    parent := CASE WHEN TG_OP = 'DELETE' THEN OLD.definition_id ELSE NEW.definition_id END;
    SELECT status INTO parent_status FROM nursing.procedure_definitions WHERE id = parent;
    IF parent_status IS DISTINCT FROM 'DRAFT' THEN
        RAISE EXCEPTION 'the items of a published procedure definition cannot be changed' USING ERRCODE = 'insufficient_privilege';
    END IF;
    RETURN CASE WHEN TG_OP = 'DELETE' THEN OLD ELSE NEW END;
END $$;

CREATE TRIGGER procedure_items_guard
    BEFORE INSERT OR UPDATE OR DELETE ON nursing.procedure_items
    FOR EACH ROW EXECUTE FUNCTION nursing.guard_items();

-- A signed record of one procedure in an encounter. Never changed or removed.
CREATE TABLE nursing.procedure_records (
    seq                  bigserial    NOT NULL UNIQUE,
    id                   uuid PRIMARY KEY,
    encounter_id         uuid         NOT NULL,
    definition_id        uuid         NOT NULL REFERENCES nursing.procedure_definitions (id),
    definition_code      varchar(40)  NOT NULL,
    definition_version   integer      NOT NULL,
    professional_id      uuid         NOT NULL,
    author_name          varchar(160) NOT NULL,
    outcome              varchar(10)  NOT NULL CHECK (outcome IN ('PERFORMED', 'DECLINED', 'ESCALATED')),
    suitability_checked  boolean      NOT NULL,
    equipment_checked    boolean      NOT NULL,
    prescription_verified boolean,
    patient_items_verified boolean,
    waste_disposed       boolean      NOT NULL,
    instructions_given   boolean      NOT NULL,
    note_enc             text         NOT NULL,
    signed_at            timestamptz  NOT NULL,
    CONSTRAINT procedure_performed_ck CHECK (outcome <> 'PERFORMED'
        OR (suitability_checked AND equipment_checked AND waste_disposed AND instructions_given))
);

CREATE INDEX procedure_records_encounter_idx ON nursing.procedure_records (encounter_id, seq);
CREATE UNIQUE INDEX procedure_one_performed_per_encounter ON nursing.procedure_records (encounter_id, definition_code)
    WHERE outcome = 'PERFORMED';

CREATE FUNCTION nursing.refuse_change() RETURNS trigger
    LANGUAGE plpgsql AS $$
BEGIN
    RAISE EXCEPTION 'procedure_records is append-only' USING ERRCODE = 'insufficient_privilege';
END $$;

CREATE TRIGGER procedure_records_no_change
    BEFORE UPDATE OR DELETE ON nursing.procedure_records
    FOR EACH ROW EXECUTE FUNCTION nursing.refuse_change();

CREATE TABLE nursing.idempotency_keys (
    user_id      uuid        NOT NULL,
    idem_key     varchar(64) NOT NULL,
    request_hash char(64)    NOT NULL,
    resource_id  uuid        NOT NULL,
    created_at   timestamptz NOT NULL,
    PRIMARY KEY (user_id, idem_key)
);

DO $$
BEGIN
    IF EXISTS (SELECT 1 FROM pg_roles WHERE rolname = 'afya_m_nursing') THEN
        REVOKE UPDATE, DELETE, TRUNCATE ON nursing.procedure_records FROM afya_m_nursing;
        REVOKE TRUNCATE ON nursing.procedure_definitions FROM afya_m_nursing;
        REVOKE TRUNCATE ON nursing.procedure_items FROM afya_m_nursing;
    END IF;
END $$;
