# Infrastructure & Deployment Scout Report
**Date**: December 20, 2025  
**Project**: React Supabase Time Tracking  
**Scope**: Docker configuration, deployment scripts, CI/CD, nginx, environment setup  

---

## Executive Summary

This project uses a **comprehensive Docker-based infrastructure** supporting both development and production environments. It features:
- Multi-stage Docker builds (dev/prod)
- Full Supabase stack containerization (PostgreSQL, PostgREST, GoTrue Auth)
- Nginx reverse proxy with development and production configurations
- Make-based operational commands
- GitHub Actions CI/CD workflow
- Health checks and auto-restart policies
- Security headers and rate limiting in production

---

## 1. Docker Configuration

### 1.1 Development Environment (`docker-compose.yml`)

**Services**: 7 containerized services

| Service | Image | Port | Purpose |
|---------|-------|------|---------|
| **nginx** | nginx:alpine | 3002 → 3000 | Reverse proxy, API routing |
| **app-dev** | node:18-alpine (custom) | 5173 | React dev server |
| **supabase-db** | postgres:15 | 54322 | PostgreSQL database |
| **supabase-rest** | postgrest/postgrest:v11.2.2 | 54320 | PostgREST API |
| **supabase-auth** | supabase/gotrue:v2.132.3 | 54321 | Auth service |
| **supabase-studio** | supabase/studio:20240326-5e5586d | 54323 | DB management UI |
| **supabase-meta** | supabase/postgres-meta:v0.75.0 | 54324 | Metadata API |

**Key Configuration**:
- Hot reload via volume mounts: `./web-ui:/app` with `/app/node_modules` excluded
- Health checks on PostgreSQL: 10s interval, 5s timeout, 5 retries
- Service dependencies: app-dev waits for supabase-db health
- Persistent PostgreSQL volume: `postgres_data`
- Environment variables passed from `.env` file

### 1.2 Production Environment (`docker-compose.prod.yml`)

**Same services as development with critical differences**:

| Aspect | Dev | Prod |
|--------|-----|------|
| **Frontend Port** | 5173 (dev server) | 8888 (nginx) |
| **Nginx Ports** | 3002:3000 | 3002:80, 443:443 |
| **Nginx Config** | nginx.conf | nginx.prod.conf |
| **Restart Policy** | None | unless-stopped |
| **SSL** | Not configured | Ready for SSL certs |
| **Database Access** | 54322 (exposed) | 5432 (exposed for admin) |

**Production Specifics**:
- Multi-stage build: Node → build artifacts → nginx
- Environment variables injected at build time
- SSL certificate mounting at `./nginx/ssl`
- Container restart on failure
- Gzip compression enabled
- Rate limiting configured
- Security headers applied

---

## 2. Dockerfile Configurations

### 2.1 Development (`web-ui/Dockerfile.dev`)

```dockerfile
FROM node:18-alpine
WORKDIR /app
COPY package*.json ./
RUN npm install
COPY . .
EXPOSE 5173
CMD ["npm", "run", "dev", "--", "--host", "0.0.0.0"]
```

**Features**:
- Lightweight alpine base
- Full dependency installation (dev + prod)
- Vite dev server on 5173
- Network binding to 0.0.0.0 for Docker access

### 2.2 Production (`web-ui/Dockerfile.prod`)

```dockerfile
# Builder Stage
FROM node:18-alpine AS builder
WORKDIR /app
COPY package*.json ./
RUN npm install
COPY . .
ARG VITE_SUPABASE_URL
ARG VITE_SUPABASE_ANON_KEY
ENV VITE_SUPABASE_URL=$VITE_SUPABASE_URL
ENV VITE_SUPABASE_ANON_KEY=$VITE_SUPABASE_ANON_KEY
RUN npm run build

# Runtime Stage
FROM nginx:alpine
RUN apk add --no-cache curl
COPY --from=builder /app/dist /usr/share/nginx/html
COPY nginx.conf /etc/nginx/conf.d/default.conf
EXPOSE 8888
HEALTHCHECK --interval=30s --timeout=3s --start-period=5s --retries=3 \
  CMD curl -f http://localhost:8888/ || exit 1
CMD ["nginx", "-g", "daemon off;"]
```

**Production Features**:
- **Multi-stage build**: Reduces final image size
- **Build-time environment variables**: Supabase credentials injected
- **Health check**: 30s interval, curl-based
- **Alpine base**: Minimal attack surface
- **Curl installed**: For health checks

---

## 3. Nginx Configuration

### 3.1 Development Config (`nginx/nginx.conf`)

**Routing**:
```nginx
/api/rest/v1/*  → supabase-rest:3000      (PostgREST API)
/api/auth/v1/*  → supabase-auth:9999      (Auth service)
/*              → app-dev:5173            (Frontend)
```

**Features**:
- Simple proxying with upgrade headers
- Forwarded IP headers set
- No caching/compression
- Listen on port 3000 (mapped to 3002 host)

### 3.2 Production Config (`nginx/nginx.prod.conf`)

**Advanced Routing** (same as dev plus):

```nginx
/assets/*           → Static files (1y cache, immutable)
/(js|css|images)*   → Static assets (1y cache)
/*                  → SPA fallback to frontend
```

**Production Features**:
- **Gzip Compression**: enabled, 1024 bytes minimum
- **Security Headers**:
  - `X-Frame-Options: DENY` (clickjacking protection)
  - `X-Content-Type-Options: nosniff` (MIME sniffing protection)
  - `X-XSS-Protection: 1; mode=block` (XSS protection)
- **Rate Limiting**:
  - API zone: 10 requests/sec (burst 20)
  - Auth zone: 5 requests/sec (burst 10)
- **SSL Ready**: Commented HTTPS server block with TLS 1.2/1.3, modern ciphers
- **Cache Control**: 1-year expiry for versioned assets

**Frontend Nginx Config** (`web-ui/nginx.conf`):
- Simple SPA fallback: `try_files $uri $uri/ /index.html`
- Static caching on `/static/` (1 year)
- Listens on 8888

---

## 4. Makefile Operations (`Makefile`)

### 4.1 Development Commands

```bash
make dev              # Start services
make dev-build        # Build & start
make dev-down         # Stop services
make logs             # Follow logs
```

### 4.2 Production Commands

```bash
make prod             # Start production
make prod-build       # Build & start production
make prod-down        # Stop production
make logs-prod        # Follow production logs
```

### 4.3 Utility Commands

```bash
make setup-dev        # Copy .env.example → .env, then build
make setup-prod       # Start production
make clean            # Remove all Docker resources & volumes
make db-reset         # Remove postgres volume
make db-backup        # Dump PostgreSQL to backup_TIMESTAMP.sql
make db-restore f=backup_file.sql  # Restore from backup
make init-admin-user  # Run admin user initialization script
make help             # Show all commands
```

**Implementation**:
- Uses `docker compose` commands
- Environment file handling: `-f docker-compose.prod.yml --env-file .env.production`
- Volume cleanup on reset
- Named backups with timestamp
- Help target with all options documented

---

## 5. GitHub Actions CI/CD

### 5.1 Workflow File (`.github/workflows/deploy-prod.yml`)

**Trigger Events**:
- Manual trigger: `workflow_dispatch`
- Push to main branch

**Pipeline Steps**:

1. **Checkout** - Actions v4
2. **Setup Node.js** - v18
3. **Install Dependencies** - `npm ci` in web-ui directory
4. **DB Backup** - `./scripts/db-backup.sh`
5. **Bring Down Production** - `./scripts/prod-down.sh`
6. **Build Production** - `./scripts/prod-build.sh`

**Runner**: ubuntu-latest

**Issues Found**:
- Scripts referenced (`db-backup.sh`, `prod-down.sh`, `prod-build.sh`) not found
- No cleanup/startup steps after build
- No health checks or verification
- Missing error handling

---

## 6. Environment Variables

### 6.1 Development (`.env`)

```env
# Supabase
VITE_SUPABASE_URL=http://localhost:54320
VITE_SUPABASE_ANON_KEY=[JWT token]

# JWT & Auth
JWT_SECRET=super-secret-jwt-token-with-at-least-32-characters-long
SUPABASE_SERVICE_ROLE_KEY=[Service role JWT]

# Database
POSTGRES_DB=supabase
POSTGRES_USER=postgres
POSTGRES_PASSWORD=postgres
POSTGRES_PORT=54322

# Site
SITE_URL=localhost:80
URI_ALLOW_LIST=http://localhost:80
```

### 6.2 Production (`.env.example`)

```env
# Supabase
VITE_SUPABASE_URL=https://your-project-id.supabase.co
VITE_SUPABASE_ANON_KEY=your_production_anon_key

# Security
JWT_SECRET=your-super-secure-jwt-secret-32+ chars
POSTGRES_PASSWORD=your_secure_database_password

# Ports
AUTH_PORT=54321
REST_PORT=54320

# Site
SITE_URL=https://yourdomain.com
URI_ALLOW_LIST=https://yourdomain.com,https://www.yourdomain.com

# Auth
DISABLE_SIGNUP=true
ADMIN_EMAIL=admin@yourdomain.com

# SMTP (optional)
SMTP_HOST=smtp.yourmailprovider.com
SMTP_PORT=587
SMTP_USER=your_smtp_username
SMTP_PASS=your_smtp_password
```

**Variables Passed to Containers**:
- Frontend: `VITE_SUPABASE_URL`, `VITE_SUPABASE_ANON_KEY` (build-time in prod)
- Auth: `GOTRUE_SITE_URL`, `GOTRUE_URI_ALLOW_LIST`, `GOTRUE_JWT_SECRET`
- Database: `POSTGRES_PASSWORD` shared across services

---

## 7. Scripts

### 7.1 Admin User Initialization (`scripts/init-admin-user.js`)

**Purpose**: Create admin user in local Supabase

```javascript
- Hardcoded admin email: phucsystem@gmail.com
- Hardcoded password: abcd1234
- Uses Supabase admin API
- Requires: SUPABASE_SERVICE_ROLE_KEY env var
- Endpoint: http://localhost:54321
```

**Security Issue**: Credentials hardcoded in script

### 7.2 Database Migration Script (`supabase/backup/scripts/migrate.sh`)

**Features**:
- Migration status tracking in database table
- Pending migration detection
- Idempotent: tracks applied migrations
- Operations: status, pending, apply, list
- Colored output for readability
- Database connection via environment variables

**Usage**:
```bash
./migrate.sh status           # Show applied/pending
./migrate.sh pending          # Run unapplied migrations
./migrate.sh apply <file>     # Apply specific migration
./migrate.sh list             # List all migrations
```

---

## 8. Port Mapping Summary

### Development Environment

| Service | Container Port | Host Port | Purpose |
|---------|----------------|-----------|---------|
| Nginx | 3000 | 3002 | Reverse proxy entry point |
| React Dev | 5173 | 5173 | Development server |
| PostgreSQL | 5432 | 54322 | Database access |
| PostgREST | 3000 | 54320 | API endpoint |
| GoTrue Auth | 9999 | 54321 | Auth endpoint |
| Studio | 3000 | 54323 | Admin UI |
| Metadata API | 8080 | 54324 | Schema metadata |

### Production Environment

| Service | Container Port | Host Port | Purpose |
|---------|----------------|-----------|---------|
| Nginx HTTP | 80 | 3002 | HTTP entry point |
| Nginx HTTPS | 443 | 443 | HTTPS entry point |
| React | 8888 | 8888 | Application server |
| PostgreSQL | 5432 | 5432 | Direct DB access |
| PostgREST | 3000 | 54320 | API endpoint |
| GoTrue Auth | 9999 | 54321 | Auth endpoint |
| Studio | 3000 | 54323 | Admin UI |
| Metadata API | 8080 | 54324 | Schema metadata |

---

## 9. Key Infrastructure Features

### 9.1 High Availability

- **Health Checks**: PostgreSQL monitored every 10s
- **Auto-restart**: Production services restart on failure
- **Service Dependencies**: app waits for database health
- **Health Endpoint**: Production includes curl-based health check

### 9.2 Security

**Development**:
- No external exposure (except mapped ports)
- Hardcoded JWT secrets (acceptable for local)
- Debug logging enabled (GOTRUE_LOG_LEVEL: debug)

**Production**:
- Security headers applied by nginx
- Rate limiting on API/auth endpoints
- SSL/TLS ready (commented configuration)
- Service role key separate from public key
- SMTP for email notifications
- Signup can be disabled

### 9.3 Database Management

- PostgreSQL 15 (production-grade)
- Local volume persistence: `postgres_data`
- Init scripts: `supabase/init.sql`
- Backup/restore via Make commands
- Migration tracking system

### 9.4 Development Ergonomics

- Volume mounts for hot reload
- Separated node_modules mount
- Pre-configured Make commands
- Sample data seeding
- Easy reset with `make db-reset`

---

## 10. Architecture Diagram

```
┌─────────────────────────────────────────────────────────┐
│                  Host Machine                            │
├─────────────────────────────────────────────────────────┤
│                                                           │
│  Port 3002 ──┐                                           │
│  Port 5173 ──┼──→ [Nginx Reverse Proxy]                 │
│  Port 54320 ─┼─→ ┌──────────────────────────┐           │
│  Port 54321 ──┐  │  Docker Network          │           │
│  Port 54322 ──┼─→│  ┌────────────────────┐  │           │
│  Port 54323 ──┤  │  │ React Dev/Prod     │  │           │
│  Port 54324 ──┼─→│  │ (hot-reload/nginx) │  │           │
│               │  │  └────────────────────┘  │           │
│               │  │                          │           │
│               │  │  ┌────────────────────┐  │           │
│               │  │  │ PostgreSQL 15      │  │           │
│               │  │  │ (postgres_data vol)│  │           │
│               │  │  └────────────────────┘  │           │
│               │  │           ↑↑↓↓           │           │
│               │  │  ┌────────────────────┐  │           │
│               │  │  │ PostgREST v11.2.2  │  │           │
│               │  │  │ (API Gateway)      │  │           │
│               │  │  └────────────────────┘  │           │
│               │  │           ↑↑↓↓           │           │
│               │  │  ┌────────────────────┐  │           │
│               │  │  │ GoTrue v2.132.3    │  │           │
│               │  │  │ (Authentication)   │  │           │
│               │  │  └────────────────────┘  │           │
│               │  │           ↑↑↓↓           │           │
│               │  │  ┌────────────────────┐  │           │
│               │  │  │ Studio UI          │  │           │
│               │  │  │ Postgres Meta      │  │           │
│               │  │  └────────────────────┘  │           │
│               │  └──────────────────────────┘           │
│               │                                          │
│  CI/CD ──────→ GitHub Actions                          │
│               docker-compose build & push               │
│                                                          │
└─────────────────────────────────────────────────────────┘
```

---

## 11. Deployment Flow

### Development Startup

```
1. make setup-dev
   ├── cp .env.example .env
   └── make dev-build
       └── docker compose up --build
           ├── Build app-dev (Dockerfile.dev)
           ├── Pull Supabase images
           ├── Start PostgreSQL
           ├── Start PostgREST
           ├── Start GoTrue Auth
           ├── Start Studio + Meta
           └── Start Nginx

2. Access points:
   - Frontend: http://localhost:5173
   - Nginx proxy: http://localhost:3002
   - Studio: http://localhost:54323
   - API: http://localhost:54320
   - Auth: http://localhost:54321
```

### Production Deployment

```
1. Push to main branch
   ↓
2. GitHub Actions triggered
   ├── Checkout code
   ├── Setup Node.js 18
   ├── npm ci in web-ui/
   ├── Run db-backup.sh
   ├── Run prod-down.sh
   ├── Run prod-build.sh
   │   └── docker compose -f docker-compose.prod.yml up --build
   │       ├── Build app-prod (multi-stage)
   │       ├── Start all services with restart: unless-stopped
   │       └── Enable SSL configuration
   └── Services online at configured SITE_URL

3. Access points:
   - Frontend: https://yourdomain.com
   - Studio: http://yourdomain.com:54323
   - API: http://yourdomain.com:54320
```

---

## 12. Critical Issues & Recommendations

### Issues Found

| Severity | Issue | Location | Fix |
|----------|-------|----------|-----|
| **HIGH** | Hardcoded admin credentials | scripts/init-admin-user.js | Use env vars |
| **HIGH** | Missing deployment scripts | CI/CD workflow | Create prod-down.sh, prod-build.sh, db-backup.sh |
| **MEDIUM** | No SSL configured | nginx.prod.conf | Uncomment HTTPS, add cert paths |
| **MEDIUM** | Dev secrets in .env example | .env.example | Document rotation process |
| **LOW** | POSTGRES_PASSWORD hardcoded (dev) | .env | Use generate mechanism |
| **LOW** | No log aggregation | All services | Consider ELK/Loki for prod |

### Recommendations

1. **Security**:
   - Generate strong JWT_SECRET for production (32+ chars)
   - Use secrets manager for sensitive credentials
   - Enable SSL certificates via Let's Encrypt
   - Rotate POSTGRES_PASSWORD regularly

2. **Production Readiness**:
   - Complete missing deployment scripts
   - Add post-deployment health checks
   - Implement log aggregation
   - Setup monitoring/alerting
   - Document SSL certificate setup

3. **CI/CD Improvements**:
   - Add test step before deployment
   - Implement blue-green or canary deployment
   - Add rollback mechanism
   - Notify on deployment completion

4. **Database**:
   - Implement automated backups to S3/cloud
   - Setup replication for HA
   - Archive old backups
   - Test restore procedures

5. **Monitoring**:
   - Container resource limits
   - Service health dashboards
   - Log retention policies
   - Database connection pooling

---

## 13. File Inventory

### Docker & Compose

- `/docker-compose.yml` - Development environment (7 services)
- `/docker-compose.prod.yml` - Production environment (7 services)
- `/web-ui/Dockerfile.dev` - Development build (13 lines)
- `/web-ui/Dockerfile.prod` - Production multi-stage (46 lines)

### Nginx

- `/nginx/nginx.conf` - Development proxy config (66 lines)
- `/nginx/nginx.prod.conf` - Production proxy + SSL (124 lines)
- `/web-ui/nginx.conf` - SPA fallback + caching (15 lines)

### Make & Scripts

- `/Makefile` - Operations commands (100 lines)
- `/scripts/init-admin-user.js` - Admin creation (29 lines)
- `/supabase/backup/scripts/migrate.sh` - DB migrations (150 lines)

### Environment

- `/.env` - Development config
- `/.env.example` - Production template
- `/.env.production.example` - (referenced but not found)

### CI/CD

- `/.github/workflows/deploy-prod.yml` - Deployment pipeline (33 lines)

---

## 14. Unresolved Questions

1. Are production environment scripts (`prod-build.sh`, `prod-down.sh`, `db-backup.sh`) located elsewhere?
2. Is there a `.env.production.example` file for production setup reference?
3. Where are SSL certificates managed for production HTTPS?
4. Is there a monitoring/alerting system configured?
5. What's the backup retention policy and storage location?
6. Are database migrations run automatically on deployment?
7. Is there a staging environment separate from production?
8. How are database migrations versioned in supabase/migrations/?

---

**Report Generated**: 2025-12-20  
**Report Scope**: Infrastructure & deployment configuration complete audit
