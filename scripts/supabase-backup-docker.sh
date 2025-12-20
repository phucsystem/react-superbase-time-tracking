#!/bin/bash

# Supabase Database Backup Script
#
# Creates a backup using PostgreSQL 15 Docker image to avoid version mismatch issues.
#
# REQUIREMENTS:
#   - Docker must be installed and running
#
# USAGE:
#   make db-backup-prod                          # Recommended
#   ./scripts/supabase-backup-docker.sh
#   ./scripts/supabase-backup-docker.sh --env .env.production
#   ./scripts/supabase-backup-docker.sh --output-dir /path/to/backups
#
# FEATURES:
#   - No local PostgreSQL installation required
#   - Always uses correct PostgreSQL version (15)
#   - Automatic compression with gzip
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

# Backup directory
BACKUP_DIR="${PROJECT_ROOT}/backups"

# Parse command line arguments
while [[ $# -gt 0 ]]; do
  case $1 in
    --env)
      ENV_FILE="$2"
      shift 2
      ;;
    --output-dir)
      BACKUP_DIR="$2"
      shift 2
      ;;
    -h|--help)
      echo "Usage: $0 [OPTIONS]"
      echo ""
      echo "Options:"
      echo "  --env FILE         Path to .env file (default: .env)"
      echo "  --output-dir DIR   Backup output directory (default: ./backups)"
      echo "  -h, --help         Show this help message"
      echo ""
      echo "Example:"
      echo "  $0 --env .env.production --output-dir /path/to/backups"
      exit 0
      ;;
    *)
      echo -e "${RED}Error: Unknown option $1${NC}"
      exit 1
      ;;
  esac
done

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

# Create backup directory if it doesn't exist
mkdir -p "$BACKUP_DIR"

# Generate backup filename with timestamp
TIMESTAMP=$(date +%Y%m%d_%H%M%S)
BACKUP_FILE="${BACKUP_DIR}/supabase_backup_${TIMESTAMP}.sql"

echo -e "${GREEN}Starting backup using PostgreSQL 15 Docker image...${NC}"
echo "  Database: $POSTGRES_DB"
echo "  Host: $POSTGRES_HOST:$POSTGRES_PORT"
echo "  User: $POSTGRES_USER"
echo "  Output: $BACKUP_FILE"
echo ""

# Run pg_dump using Docker with PostgreSQL 15
# Note: --verbose output goes to stderr (terminal), SQL dump goes to stdout (file)
if docker run --rm \
    -e PGPASSWORD="$POSTGRES_PASSWORD" \
    postgres:15 \
    pg_dump \
    -h "$POSTGRES_HOST" \
    -p "$POSTGRES_PORT" \
    -U "$POSTGRES_USER" \
    -d "$POSTGRES_DB" \
    --verbose \
    --clean \
    --if-exists \
    --no-owner \
    --no-privileges \
    > "$BACKUP_FILE"; then

  # Get file size
  BACKUP_SIZE=$(du -h "$BACKUP_FILE" | cut -f1)

  echo ""
  echo -e "${GREEN}✓ Backup completed successfully!${NC}"
  echo "  File: $BACKUP_FILE"
  echo "  Size: $BACKUP_SIZE"

  # Optionally compress the backup
  if command -v gzip &> /dev/null; then
    echo ""
    echo -e "${GREEN}Compressing backup...${NC}"
    gzip "$BACKUP_FILE"
    COMPRESSED_FILE="${BACKUP_FILE}.gz"
    COMPRESSED_SIZE=$(du -h "$COMPRESSED_FILE" | cut -f1)
    echo -e "${GREEN}✓ Backup compressed!${NC}"
    echo "  File: $COMPRESSED_FILE"
    echo "  Size: $COMPRESSED_SIZE"
  fi

  # Show recent backups
  echo ""
  echo -e "${GREEN}Recent backups in $BACKUP_DIR:${NC}"
  ls -lht "$BACKUP_DIR" | head -6

else
  echo ""
  echo -e "${RED}✗ Backup failed!${NC}"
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

  rm -f "$BACKUP_FILE"
  exit 1
fi
