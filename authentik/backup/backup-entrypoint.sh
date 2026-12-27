#!/bin/sh
set -eu

: "${POSTGRES_USER:?POSTGRES_USER is required}"
: "${POSTGRES_DB:?POSTGRES_DB is required}"
: "${POSTGRES_PASSWORD:?POSTGRES_PASSWORD is required}"
: "${RESTIC_REPOSITORY:?RESTIC_REPOSITORY is required}"
: "${RESTIC_PASSWORD:?RESTIC_PASSWORD is required}"

POSTGRES_HOST="${POSTGRES_HOST:-db}"
POSTGRES_PORT="${POSTGRES_PORT:-5432}"
DUMP_FILE="${DUMP_FILE:-/backup/authentik.dump}"
RESTIC_CACHE_DIR="${RESTIC_CACHE_DIR:-/tmp/restic-cache}"
export RESTIC_CACHE_DIR

command -v pg_dump >/dev/null
command -v restic >/dev/null

mkdir -p "$(dirname "$DUMP_FILE")" "$RESTIC_CACHE_DIR"

tmp_dump="${DUMP_FILE}.tmp.$$"
trap 'rm -f "$tmp_dump" "$DUMP_FILE"' EXIT

PGPASSWORD="$POSTGRES_PASSWORD" pg_dump \
  --host="$POSTGRES_HOST" \
  --port="$POSTGRES_PORT" \
  --username="$POSTGRES_USER" \
  --dbname="$POSTGRES_DB" \
  --format=custom \
  --file="$tmp_dump"

mv -f "$tmp_dump" "$DUMP_FILE"

restic backup \
  --tag authentik \
  --host authentik \
  /data \
  /templates \
  /certs \
  "$DUMP_FILE"
