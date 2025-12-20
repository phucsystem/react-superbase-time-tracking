#!/bin/bash

# Create Test User Script
#
# Creates a test user account via Supabase Auth API for development/testing.
#
# USAGE:
#   ./scripts/create-test-user.sh
#   ./scripts/create-test-user.sh user@example.com password123
#
# ARGUMENTS:
#   $1 - Email address (default: test@example.com)
#   $2 - Password (default: test1234)

EMAIL="${1:-test@example.com}"
PASSWORD="${2:-test1234}"

echo "Creating test user..."
echo "Email: $EMAIL"
echo "Password: $PASSWORD"

curl -X POST 'http://localhost:54321/signup' \
  -H 'Content-Type: application/json' \
  -H 'apikey: eyJhbGciOiJIUzI1NiIsInR5cCI6IkpXVCJ9.eyJyb2xlIjoiYW5vIiwiaXNzIjoic3VwYWJhc2UiLCJleHAiOjEwMDAwMDAwMDAwMDAwMDAwMH0.k3JGscajliq9Fm-AQgUsRUjfY_5NPBfiMzYHppic0yo' \
  -d "{\"email\":\"$EMAIL\",\"password\":\"$PASSWORD\"}"

echo ""
echo ""
echo "Now testing login..."

curl -X POST 'http://localhost:54321/token?grant_type=password' \
  -H 'Content-Type: application/json' \
  -H 'apikey: eyJhbGciOiJIUzI1NiIsInR5cCI6IkpXVCJ9.eyJyb2xlIjoiYW5vIiwiaXNzIjoic3VwYWJhc2UiLCJleHAiOjEwMDAwMDAwMDAwMDAwMDAwMH0.k3JGscajliq9Fm-AQgUsRUjfY_5NPBfiMzYHppic0yo' \
  -d "{\"email\":\"$EMAIL\",\"password\":\"$PASSWORD\"}"

echo ""
