#!/bin/bash
# Runs once, when the data directory is first created. Creates least-privilege roles (HCP-ARCH-003 sections 22.1 and 31.6):
#   afya_migrator     runs Flyway migrations: may create schemas and tables. Never used by the running application.
#   afya_app          the application's connection role for health checks only. It has no rights on any module schema.
#   afya_m_<schema>   one login role per module. It can read and write ONLY its own schema and cannot change the schema.
#   keycloak          owns only the keycloak database.
# Each module schema is created here (owned by afya_migrator) so default privileges can be attached to it.
# Flyway's V1 migration uses CREATE SCHEMA IF NOT EXISTS, so it stays correct where this script has not run (tests).
# PostGIS is created here by the superuser because creating the extension needs elevated rights.
set -euo pipefail

SCHEMAS="identity patients professionals facilities appointments encounters clinical nursing laboratory radiology pharmacy telehealth emergency payments followup notifications integrations audit"

PSQL=(psql -v ON_ERROR_STOP=1 --username "$POSTGRES_USER" --dbname "$POSTGRES_DB" -v dbname="$POSTGRES_DB")

"${PSQL[@]}" -v migrator_pw="$AFYA_MIGRATOR_PASSWORD" -v app_pw="$AFYA_APP_PASSWORD" -v kc_pw="$KEYCLOAK_DB_PASSWORD" <<'SQL'
CREATE EXTENSION IF NOT EXISTS postgis;

CREATE ROLE afya_migrator LOGIN NOSUPERUSER NOCREATEDB NOCREATEROLE PASSWORD :'migrator_pw' CONNECTION LIMIT 5;
CREATE ROLE afya_app      LOGIN NOSUPERUSER NOCREATEDB NOCREATEROLE PASSWORD :'app_pw'      CONNECTION LIMIT 10;
CREATE ROLE keycloak      LOGIN NOSUPERUSER NOCREATEDB NOCREATEROLE PASSWORD :'kc_pw'       CONNECTION LIMIT 20;

SELECT format('REVOKE ALL ON DATABASE %I FROM PUBLIC', :'dbname') \gexec
SELECT format('GRANT CONNECT ON DATABASE %I TO afya_migrator, afya_app', :'dbname') \gexec
SELECT format('GRANT CREATE ON DATABASE %I TO afya_migrator', :'dbname') \gexec   -- needed to add schemas for new modules
REVOKE CREATE ON SCHEMA public FROM PUBLIC;
-- Flyway keeps its history table in public; roles only need to see PostGIS objects there.
GRANT USAGE, CREATE ON SCHEMA public TO afya_migrator;
GRANT USAGE ON SCHEMA public TO afya_app;

-- Functions created by migrations are not executable by everyone by default.
ALTER DEFAULT PRIVILEGES FOR ROLE afya_migrator REVOKE EXECUTE ON FUNCTIONS FROM PUBLIC;

CREATE DATABASE keycloak OWNER keycloak;
REVOKE ALL ON DATABASE keycloak FROM PUBLIC;
SQL

for schema in $SCHEMAS; do
  var="MODULE_DB_PASSWORD_$(echo "$schema" | tr '[:lower:]' '[:upper:]')"
  pw="${!var:-}"
  if [ -z "$pw" ]; then echo "Missing $var" >&2; exit 1; fi
  "${PSQL[@]}" -v schema="$schema" -v pw="$pw" <<'SQL'
SELECT 'afya_m_' || :'schema' AS role \gset
SELECT format('CREATE ROLE %I LOGIN NOSUPERUSER NOCREATEDB NOCREATEROLE NOREPLICATION NOBYPASSRLS CONNECTION LIMIT 10 PASSWORD %L', :'role', :'pw') \gexec
SELECT format('GRANT CONNECT ON DATABASE %I TO %I', :'dbname', :'role') \gexec
SELECT format('GRANT USAGE ON SCHEMA public TO %I', :'role') \gexec
SELECT format('CREATE SCHEMA IF NOT EXISTS %I AUTHORIZATION afya_migrator', :'schema') \gexec
SELECT format('REVOKE ALL ON SCHEMA %I FROM PUBLIC', :'schema') \gexec
SELECT format('GRANT USAGE ON SCHEMA %I TO %I', :'schema', :'role') \gexec
SELECT format('ALTER DEFAULT PRIVILEGES FOR ROLE afya_migrator IN SCHEMA %I GRANT SELECT, INSERT, UPDATE, DELETE ON TABLES TO %I', :'schema', :'role') \gexec
SELECT format('ALTER DEFAULT PRIVILEGES FOR ROLE afya_migrator IN SCHEMA %I GRANT USAGE, SELECT ON SEQUENCES TO %I', :'schema', :'role') \gexec
SQL
done
