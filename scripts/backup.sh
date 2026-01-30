#!/bin/bash
set -e

# ERPNext Backup Script
# Use this for automated backups via cron

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
PROJECT_DIR="$(dirname "$SCRIPT_DIR")"
BACKUP_DIR="$PROJECT_DIR/backups"
DATE=$(date +%Y%m%d_%H%M%S)
SITE_NAME="${1:-mysite.local}"

echo "🔄 Starting backup for site: $SITE_NAME"
echo "📅 Date: $DATE"

# Create backup directory
mkdir -p "$BACKUP_DIR/$DATE"

# Database backup
echo "💾 Backing up database..."
docker compose -f "$PROJECT_DIR/docker-compose.yml" exec -T db \
    mysqldump -u root -p"${MYSQL_ROOT_PASSWORD:-admin}" \
    --all-databases --single-transaction --routines --triggers \
    > "$BACKUP_DIR/$DATE/database_backup.sql"

# Site backup (includes files)
echo "📦 Backing up site files..."
docker compose -f "$PROJECT_DIR/docker-compose.yml" exec -T backend \
    bench --site "$SITE_NAME" backup --with-files

# Copy site backup to backup directory
echo "📁 Copying backup files..."
docker compose -f "$PROJECT_DIR/docker-compose.yml" exec -T backend \
    tar -czvf - /home/frappe/frappe-bench/sites/"$SITE_NAME"/private/backups/ \
    > "$BACKUP_DIR/$DATE/site_backup.tar.gz"

# Clean old backups (keep last 7 days)
echo "🧹 Cleaning old backups..."
find "$BACKUP_DIR" -type d -mtime +7 -exec rm -rf {} + 2>/dev/null || true

# Compress database backup
gzip "$BACKUP_DIR/$DATE/database_backup.sql"

echo "✅ Backup completed successfully!"
echo "📍 Location: $BACKUP_DIR/$DATE"
echo ""
echo "Files created:"
ls -lh "$BACKUP_DIR/$DATE/"
