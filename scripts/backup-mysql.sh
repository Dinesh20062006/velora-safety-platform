#!/usr/bin/env bash
# ==============================================================================
# VELORA Automated MySQL Backup Script
# Dumps velora_db from the running velora-mysql container using --single-transaction
# and retains backups for RETENTION_DAYS (default: 7 days).
# ==============================================================================
set -euo pipefail

PROJECT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
BACKUP_DIR="${BACKUP_DIR:-${PROJECT_DIR}/backups/mysql}"
RETENTION_DAYS="${RETENTION_DAYS:-7}"
TIMESTAMP="$(date -u +%Y%m%d_%H%M%S)"

if [[ -f "${PROJECT_DIR}/.env" ]]; then
  set -a
  # shellcheck disable=SC1091
  source "${PROJECT_DIR}/.env"
  set +a
fi

DB_NAME="${DB_NAME:-velora_db}"
MYSQL_ROOT_PASSWORD="${MYSQL_ROOT_PASSWORD:?MYSQL_ROOT_PASSWORD must be set in environment or .env}"

mkdir -p "${BACKUP_DIR}"
chmod 700 "${BACKUP_DIR}"

OUT_FILE="${BACKUP_DIR}/${DB_NAME}_${TIMESTAMP}.sql.gz"

echo "[$(date -u +%FT%TZ)] Starting backup of ${DB_NAME} -> ${OUT_FILE}"

docker exec -e MYSQL_PWD="${MYSQL_ROOT_PASSWORD}" velora-mysql \
  mysqldump -u root \
  --single-transaction \
  --routines \
  --triggers \
  --events \
  --databases "${DB_NAME}" | gzip -9 > "${OUT_FILE}"

chmod 600 "${OUT_FILE}"

echo "[$(date -u +%FT%TZ)] Backup complete ($(du -h "${OUT_FILE}" | cut -f1))"

# Prune backups older than RETENTION_DAYS
find "${BACKUP_DIR}" -type f -name "${DB_NAME}_*.sql.gz" -mtime +"${RETENTION_DAYS}" -delete
echo "[$(date -u +%FT%TZ)] Pruned backups older than ${RETENTION_DAYS} days"
