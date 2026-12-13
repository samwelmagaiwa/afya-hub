-- Roles and access rights (docs/security/ROLES_THREAT_MODEL.md).
--
-- 1. A super administrator manages the admin tier; a platform administrator manages everyone else.
-- 2. A facility has exactly one active owner, the person who registered it. Admins and staff are other members.

INSERT INTO identity.roles (code, name) VALUES ('SUPER_ADMIN', 'Super administrator');

-- Whoever started the installation (granted by nobody) is the super administrator, as well as the administrator.
INSERT INTO identity.user_roles (user_id, role_code, granted_by)
SELECT user_id, 'SUPER_ADMIN', NULL
FROM identity.user_roles
WHERE role_code = 'PLATFORM_ADMIN' AND granted_by IS NULL;

ALTER TABLE facilities.facility_members DROP CONSTRAINT facility_members_member_role_check;
ALTER TABLE facilities.facility_members
    ADD CONSTRAINT facility_members_member_role_check CHECK (member_role IN ('OWNER', 'ADMIN', 'STAFF'));

-- The first member of each facility registered it, so that member is the owner.
UPDATE facilities.facility_members m
SET member_role = 'OWNER'
FROM (SELECT DISTINCT ON (facility_id) facility_id, user_id
      FROM facilities.facility_members
      WHERE member_role = 'ADMIN' AND status = 'ACTIVE'
      ORDER BY facility_id, created_at, user_id) first_member
WHERE m.facility_id = first_member.facility_id AND m.user_id = first_member.user_id;

CREATE UNIQUE INDEX facility_members_one_owner_idx ON facilities.facility_members (facility_id)
    WHERE member_role = 'OWNER' AND status = 'ACTIVE';
