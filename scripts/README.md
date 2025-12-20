# Scripts Directory

Utility scripts for database management and authentication.

## Database Backup

### `supabase-backup-docker.sh`

Docker-based backup using PostgreSQL 15 image. No version mismatch issues.

```bash
# Quick usage (recommended)
make db-backup-prod

# Direct usage
./scripts/supabase-backup-docker.sh
./scripts/supabase-backup-docker.sh --env .env.production
./scripts/supabase-backup-docker.sh --output-dir /custom/path
```

**Requirements:** Docker installed and running

**Output:** `./backups/supabase_backup_YYYYMMDD_HHMMSS.sql.gz`

**Advantages:**
- No local PostgreSQL installation required
- Always uses correct version (PostgreSQL 15)
- Works consistently across environments
- No version mismatch errors

## Authentication Scripts

### `init-admin-user.js`

Creates admin user via Supabase Admin API.

```bash
make init-admin-user
```

**Credentials:** Configured in script (phucsystem@gmail.com / abcd1234)

### `create-test-user.sh`

Creates test users for development.

```bash
# Default user (test@example.com / test1234)
./scripts/create-test-user.sh

# Custom credentials
./scripts/create-test-user.sh user@example.com password123
```

## Environment Variables

All scripts read from `.env` file by default. Override with `--env` flag:

- `POSTGRES_HOST` - Database host (default: localhost)
- `POSTGRES_PORT` - Database port (default: 54322)
- `POSTGRES_USER` - Database user (default: postgres)
- `POSTGRES_PASSWORD` - Database password
- `POSTGRES_DB` - Database name (default: supabase)
- `SUPABASE_SERVICE_ROLE_KEY` - Service role key (for admin operations)
