#!/bin/bash
set -e

# ERPNext Restore Script
# Restore from a backup created by backup.sh

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
PROJECT_DIR="$(dirname "$SCRIPT_DIR")"
BACKUP_DIR="$PROJECT_DIR/backups"
SITE_NAME="${2:-mysite.local}"

if [ -z "$1" ]; then
    echo "Usage: $0 <backup_date> [site_name]"
    echo "Example: $0 20240127_153000 mysite.local"
    echo ""
    echo "Available backups:"
    ls -1 "$BACKUP_DIR" 2>/dev/null || echo "No backups found"
    exit 1
fi

BACKUP_DATE="$1"
RESTORE_PATH="$BACKUP_DIR/$BACKUP_DATE"

if [ ! -d "$RESTORE_PATH" ]; then
    echo "❌ Backup not found: $RESTORE_PATH"
    exit 1
fi

echo "⚠️  WARNING: This will restore from backup: $BACKUP_DATE"
echo "   Site: $SITE_NAME"
echo ""
read -p "Are you sure you want to continue? (yes/no): " confirm

if [ "$confirm" != "yes" ]; then
    echo "Restore cancelled."
    exit 0
fi

echo "🔄 Starting restore..."

# Restore database
if [ -f "$RESTORE_PATH/database_backup.sql.gz" ]; then
    echo "💾 Restoring database..."
    gunzip -c "$RESTORE_PATH/database_backup.sql.gz" | \
        docker compose -f "$PROJECT_DIR/docker-compose.yml" exec -T db \
        mysql -u root -p"${MYSQL_ROOT_PASSWORD:-admin}"
fi

# Restore site files if available
if [ -f "$RESTORE_PATH/site_backup.tar.gz" ]; then
    echo "📦 Restoring site files..."
    docker compose -f "$PROJECT_DIR/docker-compose.yml" cp \
        "$RESTORE_PATH/site_backup.tar.gz" backend:/tmp/
    
    docker compose -f "$PROJECT_DIR/docker-compose.yml" exec -T backend \
        tar -xzvf /tmp/site_backup.tar.gz -C /
fi

# Clear cache
echo "🧹 Clearing cache..."
docker compose -f "$PROJECT_DIR/docker-compose.yml" exec -T backend \
    bench --site "$SITE_NAME" clear-cache

# Migrate database
echo "🔧 Running migrations..."
docker compose -f "$PROJECT_DIR/docker-compose.yml" exec -T backend \
    bench --site "$SITE_NAME" migrate

echo "✅ Restore completed successfully!"
echo "🔄 Restarting services..."
docker compose -f "$PROJECT_DIR/docker-compose.yml" restart

echo "Done! Access ERPNext at: http://localhost:${HTTP_PORT:-8080}"
