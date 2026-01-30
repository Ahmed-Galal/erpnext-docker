#!/bin/bash
set -e

# ERPNext Update Script
# Updates ERPNext to the latest version

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
PROJECT_DIR="$(dirname "$SCRIPT_DIR")"
SITE_NAME="${1:-mysite.local}"

echo "🔄 ERPNext Update Script"
echo "========================"
echo ""

# Create backup first
echo "📦 Creating backup before update..."
"$SCRIPT_DIR/backup.sh" "$SITE_NAME"

echo ""
echo "⬇️  Pulling latest images..."
docker compose -f "$PROJECT_DIR/docker-compose.yml" pull

echo ""
echo "🔄 Restarting services with new images..."
docker compose -f "$PROJECT_DIR/docker-compose.yml" up -d

echo ""
echo "⏳ Waiting for services to be ready..."
sleep 30

echo ""
echo "🔧 Running bench update..."
docker compose -f "$PROJECT_DIR/docker-compose.yml" exec -T backend \
    bench update --reset

echo ""
echo "🔧 Running migrations..."
docker compose -f "$PROJECT_DIR/docker-compose.yml" exec -T backend \
    bench --site "$SITE_NAME" migrate

echo ""
echo "🧹 Clearing cache..."
docker compose -f "$PROJECT_DIR/docker-compose.yml" exec -T backend \
    bench --site "$SITE_NAME" clear-cache

echo ""
echo "🔄 Restarting services..."
docker compose -f "$PROJECT_DIR/docker-compose.yml" restart

echo ""
echo "✅ Update completed successfully!"
echo "📍 Access ERPNext at: http://localhost:${HTTP_PORT:-8080}"
