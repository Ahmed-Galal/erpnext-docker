# ERPNext Production Deployment

A complete Docker-based ERPNext v16 deployment with automatic site creation, volume mappings for persistent data, and management scripts.

## 📋 Prerequisites

- Docker and Docker Compose installed
- At least 4GB RAM
- Domain name (for production use)

## 🚀 Quick Start

### 1. Initialize the Project

```bash
# Make scripts executable and create data directories
make init
```

### 2. Configure Environment

Edit the `.env` file with your settings:

```bash
# Edit environment file
nano .env
```

Key settings in `.env`:
```env
# ERPNext version (v15, v16)
ERPNEXT_VERSION=v16

# Site configuration
SITE_NAME=mysite.local
ADMIN_PASSWORD=admin

# Database
MYSQL_ROOT_PASSWORD=admin

# Auto-create site on first run
AUTO_CREATE_SITE=true
```

### 3. Start Services

```bash
# Start all containers - site is automatically created!
make up
```

### 4. Access ERPNext

- Open browser: http://localhost:8080
- Username: `Administrator`
- Password: (from your .env file)

## 📁 Project Structure

```
eprnext/
├── docker-compose.yml      # Main Docker Compose configuration
├── .env                    # Environment variables (your config)
├── .env.example            # Environment template
├── Makefile                # Convenience commands
├── README.md               # This file
├── configs/
│   └── mariadb/
│       └── conf.d/
│           └── erpnext.cnf # MariaDB configuration
├── scripts/
│   ├── init.sh             # Initialization script
│   ├── backup.sh           # Backup script
│   ├── restore.sh          # Restore script
│   └── update.sh           # Update script
├── data/                   # Persistent data (bind mounted)
│   ├── sites/              # ⭐ ERPNext sites (your site data)
│   ├── logs/               # Application logs
│   ├── mariadb/            # Database files
│   ├── redis-cache/        # Redis cache data
│   ├── redis-queue/        # Redis queue data
│   └── redis-socketio/     # Redis Socket.IO data
└── backups/                # Backup storage
```

## 🔄 Automatic Site Creation

The deployment includes an **auto-setup feature**:

1. **First run (fresh install)**: If `AUTO_CREATE_SITE=true` and no site exists, it automatically creates the site with ERPNext installed.

2. **Subsequent runs**: If the site already exists (e.g., from your GitHub repo), it skips creation and runs migrations instead.

3. **Restore from backup**: Set `AUTO_CREATE_SITE=false` to skip auto-creation when restoring.

This makes it easy to:
- Store your site configuration in GitHub
- Clone and deploy to new environments
- Restore from backups without conflicts

## 🛠️ Management Commands

Use `make help` to see all available commands:

```bash
# Show all commands
make help

# Start/Stop services
make up              # Start with auto-site creation
make up-logs         # Start and show logs
make down            # Stop all services
make restart         # Restart services

# View logs
make logs            # All services
make logs SERVICE=backend
make logs-site       # View site creation logs

# Shell access
make shell           # Backend container bash
make shell-db        # MySQL shell

# Site management
make migrate         # Run migrations
make clear-cache     # Clear site cache
make set-default     # Set site as default

# Apps
make install-app APP=hrms
make get-app REPO=https://github.com/frappe/hrms

# Backup/Restore
make backup
make restore DATE=20240127_153000

# Updates
make update
make pull
```

## 🏗️ Architecture

| Service | Description | Port |
|---------|-------------|------|
| **frontend** | Nginx reverse proxy | 8080 |
| **backend** | Gunicorn application server | Internal |
| **websocket** | Socket.IO real-time server | Internal |
| **scheduler** | Background job scheduler | - |
| **queue-default/short/long** | Background workers | - |
| **create-site** | Auto site creation (runs once) | - |
| **configurator** | Sets up config (runs once) | - |
| **db** | MariaDB 10.11 | Internal |
| **redis-*** | Redis 7 Alpine instances | Internal |

## 🔧 Configuration Options

### Environment Variables (.env)

| Variable | Default | Description |
|----------|---------|-------------|
| `ERPNEXT_VERSION` | v16 | ERPNext version (v15, v16) |
| `SITE_NAME` | mysite.local | Your site name |
| `ADMIN_PASSWORD` | admin | Administrator password |
| `MYSQL_ROOT_PASSWORD` | admin | Database root password |
| `HTTP_PORT` | 8080 | Web access port |
| `AUTO_CREATE_SITE` | true | Auto-create site on first run |
| `INSTALL_APPS` | erpnext | Apps to install |

## 📦 Using with GitHub

### Store your site in GitHub

```bash
# Initialize git in your project
git init

# The .gitignore already excludes:
# - .env (your secrets)
# - data/mariadb (database files - use backups)
# - data/redis-* (cache data)

# Add site data to git (optional - for site config)
git add data/sites/

# Commit
git commit -m "Initial ERPNext setup"
```

### Clone to new environment

```bash
# Clone your repo
git clone your-repo eprnext
cd eprnext

# Copy and configure .env
cp .env.example .env
nano .env

# Start - migrations run automatically
make up
```

## 💾 Backup & Restore

### Create Backup

```bash
make backup
```

### Automated Backups (Cron)

```bash
# Add to crontab
0 2 * * * cd /path/to/eprnext && ./scripts/backup.sh mysite.local >> /var/log/erpnext-backup.log 2>&1
```

### Restore from Backup

```bash
# First, set AUTO_CREATE_SITE=false in .env
# Then restore
make restore DATE=20240127_153000
```

## 🔄 Updating ERPNext

```bash
# Update with automatic backup
make update
```

Or update the version in `.env`:
```env
ERPNEXT_VERSION=v16.1.0
```

Then:
```bash
make pull
make up
make migrate
```

## 🐛 Troubleshooting

### Check site creation logs
```bash
make logs-site
```

### Site not loading
```bash
make ps
make logs SERVICE=backend
```

### Database issues
```bash
make logs SERVICE=db
make shell-db
```

### Reset everything
```bash
make clean
make init
make up
```

## 📞 Support

- ERPNext: https://erpnext.com
- Frappe Framework: https://frappeframework.com
- Community Forum: https://discuss.frappe.io
- GitHub: https://github.com/frappe/erpnext
