#!/usr/bin/env bash
# Creates infrastructure/docker/.env with random development secrets. Refuses to overwrite an existing file.
# The values are never printed.
set -euo pipefail

target="$(cd "$(dirname "$0")/../docker" && pwd)/.env"
if [ -e "$target" ]; then
  echo "$target already exists; delete it first if you really want new secrets." >&2
  exit 1
fi

key32() { python3 -c 'import secrets,base64; print(base64.b64encode(secrets.token_bytes(32)).decode())' 2>/dev/null || python -c 'import secrets,base64; print(base64.b64encode(secrets.token_bytes(32)).decode())'; }
rand() { python3 -c 'import secrets; print(secrets.token_urlsafe(32))' 2>/dev/null || python -c 'import secrets; print(secrets.token_urlsafe(32))'; }

umask 077
cat > "$target" <<EOF
POSTGRES_SUPERUSER_PASSWORD=$(rand)
AFYA_MIGRATOR_PASSWORD=$(rand)
AFYA_APP_PASSWORD=$(rand)
KEYCLOAK_DB_PASSWORD=$(rand)
REDIS_PASSWORD=$(rand)
RABBITMQ_USER=afya
RABBITMQ_PASSWORD=$(rand)
KEYCLOAK_ADMIN_USER=afya-admin
KEYCLOAK_ADMIN_PASSWORD=$(rand)
FIELD_KEY=$(key32)
BLIND_INDEX_KEY=$(key32)
EOF

for schema in identity patients professionals facilities appointments encounters clinical nursing laboratory radiology pharmacy telehealth emergency payments followup notifications integrations audit; do
  echo "MODULE_DB_PASSWORD_$(echo "$schema" | tr '[:lower:]' '[:upper:]')=$(rand)" >> "$target"
done
echo "Created $target"
