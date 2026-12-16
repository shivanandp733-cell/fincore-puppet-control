#!/bin/bash
set -euo pipefail

BACKUP_DIR="/var/backups/postgresql"
TIMESTAMP=$(date +%Y%m%d_%H%M%S)
BACKUP_FILE="${BACKUP_DIR}/fincore_${TIMESTAMP}.sql.gz"

mkdir -p "$BACKUP_DIR"

sudo -u postgres pg_dump fincore | gzip > "$BACKUP_FILE"

find "$BACKUP_DIR" -type f -name 'fincore_*.sql.gz' -mtime +7 -delete
