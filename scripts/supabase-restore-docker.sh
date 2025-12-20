#!/bin/bash

# Supabase Database Restore Script
#
# Restores a database backup using PostgreSQL 15 Docker image to avoid version mismatch issues.
#
# REQUIREMENTS:
#   - Docker must be installed and running
#
# USAGE:
#   make db-restore-prod f=backups/backup.sql.gz   # Recommended
#   ./scripts/supabase-restore-docker.sh backups/backup.sql
#   ./scripts/supabase-restore-docker.sh backups/backup.sql.gz
#   ./scripts/supabase-restore-docker.sh --env .env.production backups/backup.sql.gz
#
# FEATURES:
#   - No local PostgreSQL installation required
#   - Always uses correct PostgreSQL version (15)
#   - Handles both .sql and .sql.gz files
#   - Automatic decompression
#   - Works consistently across environments
#   - Detailed error reporting

set -e  # Exit on error

# Colors for output
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
NC='\033[0m' # No Color

# Script directory
SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
PROJECT_ROOT="$(dirname "$SCRIPT_DIR")"

# Default environment file
ENV_FILE="${PROJECT_ROOT}/.env"

# Backup file
BACKUP_FILE=""

# Parse command line arguments
while [[ $# -gt 0 ]]; do
  case $1 in
    --env)
      ENV_FILE="$2"
      shift 2
      ;;
    -h|--help)
      echo "Usage: $0 [OPTIONS] BACKUP_FILE"
      echo ""
      echo "Arguments:"
      echo "  BACKUP_FILE        Path to backup file (.sql or .sql.gz)"
      echo ""
      echo "Options:"
      echo "  --env FILE         Path to .env file (default: .env)"
      echo "  -h, --help         Show this help message"
      echo ""
      echo "Example:"
      echo "  $0 --env .env.production backups/backup.sql.gz"
      exit 0
      ;;
    *)
      if [ -z "$BACKUP_FILE" ]; then
        BACKUP_FILE="$1"
      else
        echo -e "${RED}Error: Unknown option $1${NC}"
        exit 1
      fi
      shift
      ;;
  esac
done

# Validate backup file argument
if [ -z "$BACKUP_FILE" ]; then
  echo -e "${RED}Error: Backup file not specified${NC}"
  echo "Usage: $0 [OPTIONS] BACKUP_FILE"
  exit 1
fi

# Check if backup file exists
if [ ! -f "$BACKUP_FILE" ]; then
  echo -e "${RED}Error: Backup file not found: $BACKUP_FILE${NC}"
  exit 1
fi

# Check if .env file exists
if [ ! -f "$ENV_FILE" ]; then
  echo -e "${RED}Error: Environment file not found: $ENV_FILE${NC}"
  echo "Please create the file or specify a different path with --env"
  exit 1
fi

echo -e "${GREEN}Loading environment from: $ENV_FILE${NC}"

# Load environment variables safely (handle special characters)
export $(grep -v '^#' "$ENV_FILE" | sed 's/^\([^=]*\)=\(.*\)/\1="\2"/' | xargs)

# Validate required environment variables
if [ -z "$POSTGRES_USER" ]; then
  echo -e "${RED}Error: POSTGRES_USER not set in $ENV_FILE${NC}"
  exit 1
fi

if [ -z "$POSTGRES_PASSWORD" ]; then
  echo -e "${RED}Error: POSTGRES_PASSWORD not set in $ENV_FILE${NC}"
  exit 1
fi

if [ -z "$POSTGRES_DB" ]; then
  POSTGRES_DB="supabase"
  echo -e "${YELLOW}Warning: POSTGRES_DB not set, using default: $POSTGRES_DB${NC}"
fi

# Default to localhost and standard port if not specified
POSTGRES_HOST="${POSTGRES_HOST:-localhost}"
POSTGRES_PORT="${POSTGRES_PORT:-5432}"

echo -e "${GREEN}Starting restore using PostgreSQL 15 Docker image...${NC}"
echo "  Database: $POSTGRES_DB"
echo "  Host: $POSTGRES_HOST:$POSTGRES_PORT"
echo "  User: $POSTGRES_USER"
echo "  Backup: $BACKUP_FILE"
echo ""

# Detect if file is compressed
IS_COMPRESSED=false
if [[ "$BACKUP_FILE" == *.gz ]]; then
  IS_COMPRESSED=true
  echo -e "${GREEN}Detected compressed backup file${NC}"
fi

# Restore the database
echo -e "${GREEN}Restoring database...${NC}"

if [ "$IS_COMPRESSED" = true ]; then
  # Decompress and restore
  if gunzip -c "$BACKUP_FILE" | docker run --rm -i \
      -e PGPASSWORD="$POSTGRES_PASSWORD" \
      postgres:15 \
      psql \
      -h "$POSTGRES_HOST" \
      -p "$POSTGRES_PORT" \
      -U "$POSTGRES_USER" \
      -d "$POSTGRES_DB" \
      --quiet; then

    echo ""
    echo -e "${GREEN}✓ Restore completed successfully!${NC}"
  else
    echo ""
    echo -e "${RED}✗ Restore failed!${NC}"
    echo ""
    echo -e "${YELLOW}Connection details used:${NC}"
    echo "  Host: $POSTGRES_HOST"
    echo "  Port: $POSTGRES_PORT"
    echo "  User: $POSTGRES_USER"
    echo "  Database: $POSTGRES_DB"
    echo ""
    echo -e "${YELLOW}Troubleshooting:${NC}"
    echo "  1. Check if the database server is accessible"
    echo "  2. Verify credentials in $ENV_FILE"
    echo "  3. Ensure port $POSTGRES_PORT is not blocked by firewall"
    echo "  4. Verify the backup file is not corrupted"
    exit 1
  fi
else
  # Restore uncompressed file
  if docker run --rm -i \
      -e PGPASSWORD="$POSTGRES_PASSWORD" \
      postgres:15 \
      psql \
      -h "$POSTGRES_HOST" \
      -p "$POSTGRES_PORT" \
      -U "$POSTGRES_USER" \
      -d "$POSTGRES_DB" \
      --quiet < "$BACKUP_FILE"; then

    echo ""
    echo -e "${GREEN}✓ Restore completed successfully!${NC}"
  else
    echo ""
    echo -e "${RED}✗ Restore failed!${NC}"
    echo ""
    echo -e "${YELLOW}Connection details used:${NC}"
    echo "  Host: $POSTGRES_HOST"
    echo "  Port: $POSTGRES_PORT"
    echo "  User: $POSTGRES_USER"
    echo "  Database: $POSTGRES_DB"
    echo ""
    echo -e "${YELLOW}Troubleshooting:${NC}"
    echo "  1. Check if the database server is accessible"
    echo "  2. Verify credentials in $ENV_FILE"
    echo "  3. Ensure port $POSTGRES_PORT is not blocked by firewall"
    echo "  4. Verify the backup file is not corrupted"
    exit 1
  fi
fi

# Apply API permissions for Supabase
echo ""
echo -e "${GREEN}Applying API permissions...${NC}"

if docker run --rm \
    -e PGPASSWORD="$POSTGRES_PASSWORD" \
    postgres:15 \
    psql \
    -h "$POSTGRES_HOST" \
    -p "$POSTGRES_PORT" \
    -U "$POSTGRES_USER" \
    -d "$POSTGRES_DB" \
    --quiet \
    -c "GRANT USAGE ON SCHEMA public TO anon, authenticated, service_role; GRANT SELECT, INSERT, UPDATE, DELETE ON ALL TABLES IN SCHEMA public TO anon, authenticated; GRANT ALL ON ALL TABLES IN SCHEMA public TO service_role; GRANT USAGE ON ALL SEQUENCES IN SCHEMA public TO anon, authenticated, service_role;"; then

  echo -e "${GREEN}✓ Permissions applied successfully!${NC}"
else
  echo -e "${YELLOW}⚠ Warning: Failed to apply permissions (database might not be Supabase)${NC}"
fi

echo ""
echo -e "${GREEN}Restore process completed!${NC}"
