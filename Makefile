.PHONY: dev prod dev-build prod-build dev-down prod-down logs clean db-init db-init-sql init-admin-user db-backup-prod db-restore-prod migrate-to-hosted frontend-dev frontend-dev-down frontend-logs

# Development commands
dev:
	@echo "Starting development environment..."
	docker compose up

dev-build:
	@echo "Building and starting development environment..."
	docker compose up --build

dev-down:
	@echo "Stopping development environment..."
	docker compose down

# Production commands
prod:
	@echo "Starting production environment..."
	docker compose -f docker-compose.prod.yml up

prod-build:
	@echo "Building and starting production environment..."
	docker compose -f docker-compose.prod.yml up --build

prod-down:
	@echo "Stopping production environment..."
	docker compose -f docker-compose.prod.yml down

# Frontend-only commands (with Supabase Cloud)
frontend-dev:
	@echo "Starting frontend development with Supabase Cloud..."
	@echo "Make sure .env has VITE_SUPABASE_URL and VITE_SUPABASE_ANON_KEY"
	docker compose -f docker-compose.frontend.yml up

frontend-dev-build:
	@echo "Building and starting frontend development with Supabase Cloud..."
	docker compose -f docker-compose.frontend.yml up --build

frontend-dev-down:
	@echo "Stopping frontend development..."
	docker compose -f docker-compose.frontend.yml down

frontend-logs:
	@echo "Showing frontend development logs..."
	docker compose -f docker-compose.frontend.yml logs -f

# Utility commands
logs:
	@echo "Showing logs for development environment..."
	docker compose logs -f

logs-prod:
	@echo "Showing logs for production environment..."
	docker compose -f docker-compose.prod.yml logs -f

clean:
	@echo "Cleaning up Docker resources..."
	docker compose down -v
	docker compose -f docker-compose.prod.yml down -v
	docker compose -f docker-compose.frontend.yml down -v
	docker system prune -f

setup-dev:
	@echo "Setting up development environment..."
	cp .env.example .env
	@echo "Development environment file created. Starting services..."
	make dev-build

setup-prod:
	@echo "Setting up production environment..."
	make prod-build

# Database commands
db-reset:
	@echo "Resetting development database..."
	docker compose down -v
	docker volume rm react-superbase-time-tracking_postgres_data 2>/dev/null || true

db-backup:
	@echo "Creating database backup..."
	docker compose exec supabase-db pg_dump -U postgres supabase > backup_$(shell date +%Y%m%d_%H%M%S).sql

db-restore:
	@if [ -z "$$f" ]; then \
		echo "Usage: make db-restore f=backup_file.sql or f=backup_file.sql.gz"; \
		exit 1; \
	fi; \
	if [ ! -f "$$f" ]; then \
		echo "Error: File $$f not found"; \
		exit 1; \
	fi; \
	echo "Restoring database from $$f..."; \
	echo "Stopping dependent services..."; \
	docker compose stop supabase-auth supabase-rest supabase-meta supabase-studio app-dev; \
	sleep 2; \
	echo "Ensuring database is running..."; \
	docker compose up supabase-db -d; \
	sleep 3; \
	echo "Dropping and recreating database..."; \
	docker compose exec -T supabase-db psql -U postgres -c "DROP DATABASE IF EXISTS supabase;"; \
	docker compose exec -T supabase-db psql -U postgres -c "CREATE DATABASE supabase;"; \
	if echo "$$f" | grep -q '\.gz$$'; then \
		echo "Decompressing $$f and restoring..."; \
		gunzip -c "$$f" | docker compose exec -T supabase-db psql -U postgres -d supabase; \
	else \
		echo "Restoring uncompressed file..."; \
		docker compose exec -T supabase-db psql -U postgres -d supabase < "$$f"; \
	fi; \
	echo "Applying API permissions..."; \
	docker compose exec -T supabase-db psql -U postgres -d supabase -c "GRANT USAGE ON SCHEMA public TO anon, authenticated, service_role; GRANT SELECT, INSERT, UPDATE, DELETE ON ALL TABLES IN SCHEMA public TO anon, authenticated; GRANT ALL ON ALL TABLES IN SCHEMA public TO service_role; GRANT USAGE ON ALL SEQUENCES IN SCHEMA public TO anon, authenticated, service_role;"; \
	echo "Restore completed! Restarting services..."; \
	docker compose up -d

db-backup-prod:
	@echo "Creating production database backup (using Docker with PostgreSQL 15)..."
	@chmod +x ./scripts/supabase-backup-docker.sh
	./scripts/supabase-backup-docker.sh || (echo "ERROR: Backup failed with exit code $$?"; exit 1)

db-restore-prod:
	@if [ -z "$$f" ]; then \
		echo "Usage: make db-restore-prod f=backup_file.sql or f=backup_file.sql.gz"; \
		exit 1; \
	fi
	@echo "Restoring production database (using Docker with PostgreSQL 15)..."
	@chmod +x ./scripts/supabase-restore-docker.sh
	./scripts/supabase-restore-docker.sh "$$f" || (echo "ERROR: Restore failed with exit code $$?"; exit 1)

# Help
help:
	@echo "Available commands:"
	@echo ""
	@echo "Self-Hosted Supabase (local development):"
	@echo "  dev          - Start development environment (self-hosted Supabase)"
	@echo "  dev-build    - Build and start development environment"
	@echo "  dev-down     - Stop development environment"
	@echo "  prod         - Start production environment (self-hosted)"
	@echo "  prod-build   - Build and start production environment"
	@echo "  prod-down    - Stop production environment"
	@echo "  logs         - Show development logs"
	@echo "  logs-prod    - Show production logs"
	@echo ""
	@echo "Frontend-Only (with Supabase Cloud):"
	@echo "  frontend-dev       - Start frontend dev server (Vite hot reload + Supabase Cloud)"
	@echo "  frontend-dev-build - Build and start frontend dev"
	@echo "  frontend-dev-down  - Stop frontend dev"
	@echo "  frontend-logs      - Show frontend dev logs"
	@echo ""
	@echo "Utilities:"
	@echo "  clean        - Clean up all Docker resources"
	@echo "  setup-dev    - Setup development environment"
	@echo "  setup-prod   - Setup production environment"
	@echo ""
	@echo "Database:"
	@echo "  db-init      - Initialize database from scratch"
	@echo "  db-reset     - Reset development database"
	@echo "  db-backup    - Backup development database"
	@echo "  db-backup-prod - Backup production database using .env credentials"
	@echo "  db-restore   - Restore development database from backup (usage: make db-restore f=backup_file.sql or f=backup_file.sql.gz)"
	@echo "  db-restore-prod - Restore production database using .env credentials (usage: make db-restore-prod f=backup_file.sql.gz)"
	@echo "  db-check     - Check database tables and sample data"
	@echo "  db-init-sql  - Run init.sql on supabase-db"
	@echo "  init-admin-user - Run admin user initialization script"
	@echo ""
	@echo "  help         - Show this help message"

init-admin-user:
	@if [ ! -f .env ]; then echo "Error: .env file not found"; exit 1; fi
	@export $$(grep -v '^#' .env | xargs) && node ./scripts/init-admin-user.js