#!/bin/bash
# Runs once, when the data directory is first created. Creates least-privilege roles:
#   afya_migrator  runs Flyway migrations (may create schemas and tables, cannot be used by the running app)
#   afya_app       the application account: can connect and read/write data, cannot change the schema
#   keycloak       owns only the keycloak database
# PostGIS is created here by the superuser because creating the extension needs elevated rights.
# Later, per-module roles replace the broad afya_app grants (HCP-ARCH-003 sections 22.1 and 31.6).
set -euo pipefail

psql -v ON_ERROR_STOP=1 --username "$POSTGRES_USER" --dbname "$POSTGRES_DB" \
  -v migrator_pw="$AFYA_MIGRATOR_PASSWORD" -v app_pw="$AFYA_APP_PASSWORD" -v kc_pw="$KEYCLOAK_DB_PASSWORD" <<'SQL'
CREATE EXTENSION IF NOT EXISTS postgis;

CREATE ROLE afya_migrator LOGIN NOSUPERUSER NOCREATEDB NOCREATEROLE PASSWORD :'migrator_pw' CONNECTION LIMIT 5;
CREATE ROLE afya_app      LOGIN NOSUPERUSER NOCREATEDB NOCREATEROLE PASSWORD :'app_pw'      CONNECTION LIMIT 30;
CREATE ROLE keycloak      LOGIN NOSUPERUSER NOCREATEDB NOCREATEROLE PASSWORD :'kc_pw'       CONNECTION LIMIT 20;

REVOKE ALL ON DATABASE afya FROM PUBLIC;
GRANT CONNECT ON DATABASE afya TO afya_migrator, afya_app;
GRANT CREATE  ON DATABASE afya TO afya_migrator;   -- needed to create the per-module schemas
REVOKE CREATE ON SCHEMA public FROM PUBLIC;
-- Flyway keeps its history table in public; the application only needs to see PostGIS objects there.
GRANT USAGE, CREATE ON SCHEMA public TO afya_migrator;
GRANT USAGE ON SCHEMA public TO afya_app;

-- Everything the migrator creates later is usable by the application account, but only for data access.
ALTER DEFAULT PRIVILEGES FOR ROLE afya_migrator GRANT USAGE ON SCHEMAS TO afya_app;
ALTER DEFAULT PRIVILEGES FOR ROLE afya_migrator GRANT SELECT, INSERT, UPDATE, DELETE ON TABLES TO afya_app;
ALTER DEFAULT PRIVILEGES FOR ROLE afya_migrator GRANT USAGE, SELECT ON SEQUENCES TO afya_app;

CREATE DATABASE keycloak OWNER keycloak;
REVOKE ALL ON DATABASE keycloak FROM PUBLIC;
SQL
