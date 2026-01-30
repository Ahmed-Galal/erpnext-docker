#!/bin/bash
set -e

# ERPNext Initialization Script
# This script sets up the directory structure and starts the services

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
PROJECT_DIR="$(dirname "$SCRIPT_DIR")"

echo "🚀 Initializing ERPNext Production Environment..."

# Create data directories
echo "📁 Creating data directories..."
mkdir -p "$PROJECT_DIR/data/sites"
mkdir -p "$PROJECT_DIR/data/logs"
mkdir -p "$PROJECT_DIR/data/assets"
mkdir -p "$PROJECT_DIR/data/mariadb"
mkdir -p "$PROJECT_DIR/data/redis-cache"
mkdir -p "$PROJECT_DIR/data/redis-queue"
mkdir -p "$PROJECT_DIR/data/redis-socketio"
mkdir -p "$PROJECT_DIR/backups"

# Set proper permissions
echo "🔐 Setting permissions..."
chmod -R 755 "$PROJECT_DIR/data"

# Create .env from example if it doesn't exist
if [ ! -f "$PROJECT_DIR/.env" ]; then
    echo "📝 Creating .env file from template..."
    cp "$PROJECT_DIR/.env.example" "$PROJECT_DIR/.env"
    echo "⚠️  Please edit .env file with your configuration before starting!"
fi

echo "✅ Initialization complete!"
echo ""
echo "Next steps:"
echo "1. Edit .env file with your configuration (if not done)"
echo "2. Start services: docker compose up -d"
echo "3. Create your site:"
echo "   docker compose exec backend bench new-site mysite.local \\"
echo "     --admin-password admin \\"
echo "     --db-root-password admin \\"
echo "     --install-app erpnext \\"
echo "     --set-default"
echo ""
echo "4. Access ERPNext at: http://localhost:8080"
