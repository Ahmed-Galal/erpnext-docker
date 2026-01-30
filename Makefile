# ERPNext Docker Makefile
# Convenience commands for managing ERPNext deployment

.PHONY: help init up down restart logs ps shell backup restore update clean

# Load environment variables from .env
ifneq (,$(wildcard ./.env))
    include .env
    export
endif

SITE ?= $(SITE_NAME)
ADMIN_PASSWORD ?= $(ADMIN_PASSWORD)
DB_ROOT_PASSWORD ?= $(MYSQL_ROOT_PASSWORD)

help: ## Show this help message
	@echo "ERPNext Docker Management Commands"
	@echo "==================================="
	@echo ""
	@grep -E '^[a-zA-Z_-]+:.*?## .*$$' $(MAKEFILE_LIST) | awk 'BEGIN {FS = ":.*?## "}; {printf "  \033[36m%-15s\033[0m %s\n", $$1, $$2}'
	@echo ""
	@echo "Current Configuration:"
	@echo "  SITE_NAME=$(SITE_NAME)"
	@echo "  HTTP_PORT=$(HTTP_PORT)"
	@echo "  AUTO_CREATE_SITE=$(AUTO_CREATE_SITE)"

init: ## Initialize the project (create directories, .env file)
	@chmod +x scripts/*.sh
	@./scripts/init.sh

up: ## Start all services (site created automatically if AUTO_CREATE_SITE=true)
	@docker compose up -d
	@echo "Waiting for services to be ready..."
	@sleep 15
	@docker compose ps
	@echo ""
	@echo "🌐 Access ERPNext at: http://localhost:$(HTTP_PORT)"
	@echo "👤 Username: Administrator"
	@echo "🔑 Password: $(ADMIN_PASSWORD)"

up-logs: ## Start services and follow logs
	@docker compose up

down: ## Stop all services
	@docker compose down

restart: ## Restart all services
	@docker compose restart

logs: ## View logs (use: make logs SERVICE=backend)
ifdef SERVICE
	@docker compose logs -f $(SERVICE)
else
	@docker compose logs -f
endif

logs-site: ## View create-site service logs
	@docker compose logs create-site

ps: ## Show running services
	@docker compose ps

shell: ## Open shell in backend container
	@docker compose exec backend bash

shell-db: ## Open MySQL shell
	@docker compose exec db mysql -u root -p$(MYSQL_ROOT_PASSWORD)

new-site: ## Manually create a new ERPNext site
	@docker compose exec backend bench new-site $(SITE) \
		--admin-password $(ADMIN_PASSWORD) \
		--db-root-password $(MYSQL_ROOT_PASSWORD) \
		--no-mariadb-socket \
		--install-app erpnext
	@echo ""
	@echo "Site created successfully!"
	@echo "Access ERPNext at: http://localhost:$(HTTP_PORT)"
	@echo "Username: Administrator"
	@echo "Password: $(ADMIN_PASSWORD)"

backup: ## Create a backup
	@./scripts/backup.sh $(SITE)

restore: ## Restore from backup (use: make restore DATE=20240127_153000)
ifndef DATE
	@echo "Usage: make restore DATE=<backup_date>"
	@echo "Available backups:"
	@ls -1 backups/ 2>/dev/null || echo "No backups found"
else
	@./scripts/restore.sh $(DATE) $(SITE)
endif

update: ## Update ERPNext to latest version
	@./scripts/update.sh $(SITE)

migrate: ## Run database migrations
	@docker compose exec backend bench --site $(SITE) migrate

clear-cache: ## Clear site cache
	@docker compose exec backend bench --site $(SITE) clear-cache

install-app: ## Install an app (use: make install-app APP=custom_app)
ifndef APP
	@echo "Usage: make install-app APP=<app_name>"
else
	@docker compose exec backend bench --site $(SITE) install-app $(APP)
endif

get-app: ## Download an app from git (use: make get-app REPO=https://github.com/user/app)
ifndef REPO
	@echo "Usage: make get-app REPO=<git_url>"
else
	@docker compose exec backend bench get-app $(REPO)
endif

console: ## Open bench console
	@docker compose exec backend bench --site $(SITE) console

mariadb-logs: ## View MariaDB slow query log
	@docker compose exec db tail -f /var/lib/mysql/mariadb-slow.log

stats: ## Show container resource usage
	@docker stats --no-stream

clean: ## Remove all containers and volumes (DESTRUCTIVE!)
	@echo "⚠️  WARNING: This will delete all data!"
	@read -p "Are you sure? (yes/no): " confirm && [ "$$confirm" = "yes" ]
	@docker compose down -v
	@rm -rf data/
	@echo "All data has been removed."

clean-volumes: ## Remove Docker volumes only (keep local data)
	@docker compose down -v

pull: ## Pull latest Docker images
	@docker compose pull

build: ## Build/rebuild services
	@docker compose build

health: ## Check service health
	@echo "Service Health Check"
	@echo "===================="
	@docker compose ps --format "table {{.Name}}\t{{.Status}}\t{{.Ports}}"

reset-site: ## Reset site (recreate from scratch)
	@echo "⚠️  WARNING: This will delete the site and recreate it!"
	@read -p "Are you sure? (yes/no): " confirm && [ "$$confirm" = "yes" ]
	@docker compose exec backend bench drop-site $(SITE) --db-root-password $(MYSQL_ROOT_PASSWORD) --force || true
	@docker compose exec backend bench new-site $(SITE) \
		--admin-password $(ADMIN_PASSWORD) \
		--db-root-password $(MYSQL_ROOT_PASSWORD) \
		--no-mariadb-socket \
		--install-app erpnext
	@echo "Site has been reset!"

set-default: ## Set current site as default
	@docker compose exec backend bench use $(SITE)
