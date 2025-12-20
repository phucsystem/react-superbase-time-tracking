# System Architecture

**Last Updated**: 2025-12-20
**Architecture Type**: Microservices-based (Supabase BaaS)
**Deployment Model**: Docker containerized (dev & prod)

---

## High-Level Architecture

```
┌─────────────────────────────────────────────────────────────────┐
│                        End User (Browser)                        │
└────────────────────────────┬────────────────────────────────────┘
                             │ HTTPS
                             ▼
┌─────────────────────────────────────────────────────────────────┐
│                    Nginx Reverse Proxy                           │
│  ┌─────────────────────────────────────────────────────────┐   │
│  │ • Route /api/rest/v1/* → PostgREST                      │   │
│  │ • Route /api/auth/v1/* → GoTrue Auth                    │   │
│  │ • Route /* → React Frontend (SPA)                       │   │
│  │ • Security Headers, Rate Limiting, Caching             │   │
│  └─────────────────────────────────────────────────────────┘   │
└────────────────────────────┬────────────────────────────────────┘
         ┌──────────────────┬┴──────────────┬──────────────────┐
         │                  │                │                  │
         ▼                  ▼                ▼                  ▼
    ┌─────────┐      ┌──────────┐    ┌─────────────┐    ┌──────────┐
    │  React  │      │PostgREST │    │   GoTrue    │    │ Supabase │
    │Frontend │      │   API    │    │   Auth      │    │ Studio   │
    │ (SPA)   │      │ (REST)   │    │  (JWT)      │    │   (UI)   │
    └─────────┘      └────┬─────┘    └──────┬──────┘    └──────────┘
                          │                  │
                          └────────┬─────────┘
                                   │
                                   ▼
                          ┌──────────────────┐
                          │  PostgreSQL 15   │
                          │    Database      │
                          │                  │
                          │ • vendors        │
                          │ • projects       │
                          │ • tasks          │
                          │ • time_entries   │
                          │ • vendor_projects│
                          └──────────────────┘
```

---

## System Components

### 1. Frontend Application

**Technology**: React 18 + TypeScript + Vite
**Port**: 5173 (dev), 8888 (prod via nginx)
**Responsibility**: User interface, client-side routing, state management

**Key Components**:
- Pages: Dashboard, LogWork, Tasks, Vendors, Projects, Auth
- Components: Forms, Lists, Navigation
- Hooks: Custom authentication context
- Utilities: Supabase client, date formatters

**Architecture Pattern**:
- Component-based with container/presentational split
- Context API for global auth state
- useState for page-level state
- React Router for client-side routing

**Build Process**:
1. TypeScript compilation (strict mode)
2. Vite bundling (dev server during development)
3. Multi-stage Docker build (production)
4. Static asset optimization (nginx caching)

### 2. Backend API (PostgREST)

**Technology**: PostgREST v11.2.2 on PostgreSQL 15
**Port**: 54320 (direct), 54321 (via nginx)
**Responsibility**: RESTful API auto-generated from database schema

**Features**:
- Auto-generated endpoints from tables
- Support for: GET, POST, PATCH, DELETE
- Nested resource queries (e.g., `select=*, vendor(*)`)
- Filtering: `eq()`, `gte()`, `lte()`, `not()`, etc.
- Ordering: `order_by=created_at.desc`
- Pagination: `limit` and `offset` parameters

**Endpoints Generated**:
- `/api/rest/v1/vendors` - CRUD vendors
- `/api/rest/v1/projects` - CRUD projects
- `/api/rest/v1/tasks` - CRUD tasks
- `/api/rest/v1/time_entries` - CRUD time entries
- `/api/rest/v1/vendor_projects` - CRUD assignments

**Query Examples**:
```bash
# Fetch vendors with projects
GET /api/rest/v1/vendors?select=*,projects(*)

# Fetch tasks for vendor ordered by date
GET /api/rest/v1/tasks?vendor_id=eq.123&order=created_at.desc

# Count time entries
GET /api/rest/v1/time_entries?select=count()
```

### 3. Authentication Service (GoTrue)

**Technology**: Supabase GoTrue v2.132.3
**Port**: 54321 (direct), via nginx auth routes
**Responsibility**: JWT-based user authentication and session management

**Features**:
- Email/password authentication
- JWT token generation (3600s expiry)
- Session token refresh
- User metadata (role field)
- Email confirmations (disabled in dev)

**Endpoints**:
- `POST /auth/v1/signup` - Register new user
- `POST /auth/v1/token?grant_type=password` - Login
- `POST /auth/v1/token?grant_type=refresh_token` - Refresh JWT
- `POST /auth/v1/logout` - Logout
- `GET /auth/v1/user` - Get current user

**Token Claims**:
```json
{
  "sub": "user-uuid",
  "email": "user@example.com",
  "role": "vendor|manager|admin",
  "aud": "authenticated",
  "exp": 1640000000
}
```

### 4. Database (PostgreSQL 15)

**Technology**: PostgreSQL 15
**Port**: 54322 (dev), 5432 (prod)
**Responsibility**: Persistent data storage with relational schema

**Tables** (5 core):

| Table | Purpose | Key Fields |
|-------|---------|-----------|
| vendors | Vendor/developer profiles | id, name, email, rate_per_hour |
| projects | Project definitions | id, name, client_name, status |
| vendor_projects | M2M vendor-project bridge | vendor_id, project_id |
| tasks | Task definitions | id, title, vendor_id, project_id |
| time_entries | Time tracking records | id, task_id, vendor_id, duration, worked_date |

**Additional Objects**:
- 1 View: `vendor_auth_users` (auth users filtered to vendors)
- 1 Tracking Table: `migrations` (applied migrations)

**Schema Relationships**:
```
vendors (1:N)→ tasks
vendors (1:N)→ time_entries
vendors (M:M)→ projects (via vendor_projects)
projects (1:N)→ tasks
tasks (1:N)→ time_entries
```

**Indexes** (9 total):
1. vendors.email - UNIQUE (vendor lookup)
2. projects.status - Status filtering
3-4. vendor_projects.(vendor_id, project_id) - M2M queries
5-6. tasks.(vendor_id, project_id) - Task filtering
7-8. time_entries.(task_id, vendor_id) - Entry lookup
9. time_entries.start_time - Range queries for reporting

**Triggers**:
- update_*_updated_at - Auto-timestamp on INSERT/UPDATE for all tables

**Constraints**:
- Foreign keys with CASCADE/SET NULL delete behavior
- Check constraints on status enum (active/inactive)
- Unique constraint on vendor_projects (prevent duplicates)

### 5. Reverse Proxy (Nginx)

**Technology**: Nginx Alpine
**Port**: 3000 (dev), 80/443 (prod)
**Responsibility**: Request routing, security headers, caching, compression

**Development Config** (`nginx/nginx.conf`):
```nginx
# Routes
/api/rest/v1/*  → PostgREST:3000
/api/auth/v1/*  → GoTrue:9999
/*              → React Dev:5173

# Headers
X-Forwarded-For, X-Forwarded-Proto
X-Real-IP
```

**Production Config** (`nginx/nginx.prod.conf`):
```nginx
# Same routing plus:

# Security Headers
X-Frame-Options: DENY (clickjacking)
X-Content-Type-Options: nosniff (MIME sniffing)
X-XSS-Protection: 1; mode=block (XSS)

# Compression
gzip on (1KB minimum)

# Rate Limiting
API zone: 10 req/sec, burst 20
Auth zone: 5 req/sec, burst 10

# Caching
Assets: 1 year (immutable)

# SSL/TLS
Listen 443 (HTTPS, commented, ready)
TLS 1.2/1.3 ciphers
```

**Frontend SPA Fallback** (`web-ui/nginx.conf`):
```nginx
# Route all unknown paths to /index.html
try_files $uri $uri/ /index.html;

# Static caching
/static/* → 1 year cache
```

---

## Data Flow Patterns

### Create Task Flow

```
User Browser                Frontend              Backend
    │                           │                    │
    ├─ Click "Add Task"─────────→│                    │
    │                           │                    │
    │                ←─ Show Form Modal──┤           │
    │                           │                    │
    ├─ Fill form ─────────────→ │ (setState)         │
    │                           │                    │
    ├─ Click Save ─────────────→│                    │
    │                           │                    │
    │                           ├─ POST /api/rest/v1/tasks ───→
    │                           │                    │
    │                           │               (INSERT)
    │                           │               ↓ Success ↓
    │                           │               Returns task
    │                           │
    │                           ├─ Refresh TaskList────→
    │                           │                    │
    │                           ├─ GET /api/rest/v1/tasks
    │                           │                    │
    │                           ←─ tasks[]──────────┤
    │                           │
    │ ←─ Updated list ──────────┤
    │
    └─ Display new task
```

### Time Entry Logging Flow

```
Vendor                      Frontend              Backend
  │                             │                    │
  ├─ Navigate LogWork ──────────→│                    │
  │                             │                    │
  │                ←─ Fetch tasks & entries────────→│
  │                             │ GET /api/rest/v1/tasks (vendor_id=mine)
  │                             │ GET /api/rest/v1/time_entries (vendor_id=mine)
  │                             │                    │
  │                             ←─ tasks[], entries[]
  │                             │
  │ ←─ Page rendered ──────────┤
  │
  ├─ Select task ────────────→ │ (setState)
  │
  ├─ Enter duration, date ───→ │ (setState)
  │
  ├─ Click "Log" ────────────→ │
  │                             │
  │                             ├─ Calculate: start_time, end_time, duration
  │                             │
  │                             ├─ POST /api/rest/v1/time_entries ───→
  │                             │ {task_id, vendor_id, start_time, duration, ...}
  │                             │                    │
  │                             │                    ├─ INSERT
  │                             │                    ├─ Trigger: update_updated_at
  │                             │                    ├─ Returns new entry
  │                             │
  │                             ←─ Success response
  │                             │
  │                             ├─ Refresh LogWorkList
  │                             │
  │ ←─ Confirm "Entry saved" ──┤
  │
  └─ See new entry in list
```

### Dashboard Analytics Flow

```
Manager                     Frontend              Backend
  │                             │                    │
  ├─ Navigate Dashboard ─────→  │                    │
  │                             │                    │
  │              ←─ Fetch entries & vendors ───────→
  │                             │                    │
  │                             │ GET /api/rest/v1/time_entries (date range)
  │                             │ GET /api/rest/v1/vendors
  │                             │ GET /api/rest/v1/tasks
  │                             │                    │
  │                             ←─ Combined data ────
  │                             │
  │ ←─ Dashboard rendered ─────┤
  │     (Recent entries tab)
  │
  ├─ Click "Reports" tab ────→ │
  │                             │
  │ ←─ Reports & Analytics tab
  │     (default: This Week)
  │
  ├─ Filters (project, vendor) → │ (setState)
  │
  │                             ├─ Recalculate:
  │                             │  - Filter by date range + project/vendor
  │                             │  - Group by task
  │                             │  - Sum durations per task
  │                             │  - Generate chart data
  │
  │ ←─ Charts & tables updated──┤
  │
  ├─ Click "Export CSV" ─────→  │
  │                             │
  │ ←─ Download file ──────────┤
  │
  └─ CSV opens in Excel
```

---

## Authentication & Authorization

### Authentication Flow

```
User          Frontend               Auth Service       Database
 │                │                       │                │
 ├─ Email/Pass ──→│                       │                │
 │                │                       │                │
 │                ├─ POST /auth/v1/token ───→              │
 │                │  (grant_type=password)│                │
 │                │                       │                │
 │                │                       ├─ Check password │
 │                │                       ├─ Create JWT    │
 │                │                       │                │
 │                ←─ JWT token ───────────┤                │
 │                │                       │                │
 │ ←─ Session ────┤                       │                │
 │ (localStorage)                         │                │
 │
 │ (All future requests include JWT in Authorization header)
```

### Authorization Model

**Role-Based Access Control (RBAC)**:

| Route | Admin | Manager | Vendor |
|-------|-------|---------|--------|
| GET /dashboard | ✓ | ✓ | ✗ |
| GET /vendors | ✓ | ✓ | ✗ |
| POST /vendors | ✓ | ✓ | ✗ |
| GET /projects | ✓ | ✓ | ✗ |
| POST /projects | ✓ | ✓ | ✗ |
| GET /tasks | ✓ | ✓ | ✓ (own) |
| POST /tasks | ✓ | ✓ | ✗ |
| GET /log-work | ✓ | ✓ | ✓ |
| POST /time-entries | ✓ | ✓ | ✓ (own) |

**Implementation**:
- Frontend: Route guards check `user.user_metadata.role`
- Backend: RLS policies filter data by authenticated role (currently permissive)

### Row Level Security (RLS)

**Current State**: Disabled in development, basic policies in migration

**Development Policies**: Allow all authenticated users to access all data

**Production Policies Needed**:
```sql
-- Vendors can only access own tasks
CREATE POLICY "vendor_task_access"
ON tasks FOR ALL
USING (vendor_id = auth.uid() OR auth.user_metadata->>'role' = 'admin')

-- Vendors can only access own time entries
CREATE POLICY "vendor_time_entry_access"
ON time_entries FOR ALL
USING (vendor_id = auth.uid() OR auth.user_metadata->>'role' = 'admin')

-- Managers can access assigned vendors
CREATE POLICY "manager_vendor_access"
ON vendors FOR SELECT
USING (auth.user_metadata->>'role' = 'admin' OR managed_by_id = auth.uid())
```

---

## Infrastructure & Deployment

### Development Environment

**Services** (7 containers):
1. **nginx** - Reverse proxy (port 3000 → host 3002)
2. **app-dev** - React Vite dev server (port 5173)
3. **supabase-db** - PostgreSQL (port 5432 → host 54322)
4. **supabase-rest** - PostgREST (port 3000 → host 54320)
5. **supabase-auth** - GoTrue (port 9999 → host 54321)
6. **supabase-studio** - UI (port 3000 → host 54323)
7. **supabase-meta** - Metadata API (port 8080 → host 54324)

**Volumes**:
- `postgres_data` - PostgreSQL persistence
- `./web-ui:/app` - Hot reload (excludes node_modules)

**Health Checks**:
- PostgreSQL: 10s interval, 5 retries, 5s timeout
- Services wait for DB health before starting

**Network**: Docker internal network with service-to-service DNS

### Production Environment

**Same services**, different config:
- Multi-stage Docker builds
- Restart policy: unless-stopped
- SSL/TLS ready (mount certificates)
- Gzip compression enabled
- Rate limiting configured
- Security headers applied

**Build Process**:
```
Dockerfile.prod (Stage 1: Builder)
├─ Node 18 alpine
├─ npm install + npm run build
└─ Output: /app/dist (static files)

Dockerfile.prod (Stage 2: Runtime)
├─ Nginx alpine
├─ COPY /app/dist → /usr/share/nginx/html
├─ COPY nginx.conf
├─ Expose port 8888
└─ Health check (curl)
```

### Database Migrations

**Tool**: SQL-based migrations tracked in database

**Migration Files**:
1. `001_initial_schema.sql` - Core tables, triggers, indexes
2. `002_projects_and_vendor_updates.sql` - Projects, vendor_projects bridge
3. `003_create_vendor_auth_users_view.sql` - Auth integration view
4. `004_add_worked_date_to_time_entries.sql` - Timestamp enhancement

**Tracking Table** (`migrations`):
```sql
CREATE TABLE migrations (
  id SERIAL PRIMARY KEY,
  filename VARCHAR(255) UNIQUE NOT NULL,
  applied_at TIMESTAMP WITH TIME ZONE DEFAULT NOW(),
  checksum VARCHAR(64)
);
```

**Migration Script** (`supabase/backup/scripts/migrate.sh`):
- Check pending migrations
- Execute and track
- Idempotent (prevents re-running)
- Color-coded output

### CI/CD Pipeline

**Tool**: GitHub Actions (`.github/workflows/deploy-prod.yml`)

**Trigger**: Manual (`workflow_dispatch`) or push to main

**Pipeline**:
1. Checkout code
2. Setup Node.js 18
3. Install dependencies (`npm ci`)
4. Backup database
5. Stop production services
6. Build production image
7. Start production with new build

**Issues**: Referenced scripts missing (prod-build.sh, prod-down.sh, db-backup.sh)

### Environment Configuration

**Development** (`.env`):
```
VITE_SUPABASE_URL=http://localhost:54320
VITE_SUPABASE_ANON_KEY=[JWT token]
JWT_SECRET=[32+ chars]
POSTGRES_PASSWORD=postgres
POSTGRES_USER=postgres
SITE_URL=localhost:80
```

**Production** (`.env.production`):
```
VITE_SUPABASE_URL=https://your-project.supabase.co
VITE_SUPABASE_ANON_KEY=your_key
JWT_SECRET=[secure 32+ chars]
POSTGRES_PASSWORD=[secure password]
SITE_URL=https://yourdomain.com
SMTP_HOST/PORT/USER/PASS=[email config]
```

---

## Data Consistency & Integrity

### Foreign Key Constraints

| Table | FK | Delete Behavior |
|-------|-----|-----------------|
| tasks | vendor_id | CASCADE |
| tasks | project_id | SET NULL |
| time_entries | task_id | CASCADE |
| time_entries | vendor_id | CASCADE |
| vendor_projects | vendor_id | CASCADE |
| vendor_projects | project_id | CASCADE |

**Impact**: Deleting vendor deletes all tasks & entries; deleting task deletes entries

### Unique Constraints

- `vendors.email` - Prevent duplicate vendor emails
- `vendor_projects(vendor_id, project_id)` - Prevent duplicate assignments

### Automatic Timestamps

Trigger `update_*_updated_at` updates `updated_at` on every INSERT/UPDATE

---

## Performance Optimization

### Indexes (9 total)

**Lookup Indexes**:
- `vendors.email` - O(1) email lookups

**Filtering Indexes**:
- `projects.status` - O(log n) status filtering
- `tasks.vendor_id` - Vendor task filtering
- `tasks.project_id` - Project task filtering
- `time_entries.task_id` - Task entry lookup
- `time_entries.vendor_id` - Vendor entry lookup

**Range Query Index**:
- `time_entries.start_time` - Date range filtering for reports

### Recommended Additions

1. Compound index: `(vendor_id, worked_date)` - Vendor reporting
2. Partial index: `tasks(vendor_id) WHERE status='active'`
3. Full-text search index on tasks.title & description

### Query Optimization

**Nested Selects**: Reduce N+1 queries
```sql
-- Efficient: 1 query
SELECT *, vendor(*), project(*)
FROM tasks
WHERE vendor_id = 'abc123';

-- Inefficient: 1 + N queries
SELECT * FROM tasks WHERE vendor_id = 'abc123';
-- Then loop: SELECT * FROM vendors WHERE id = task.vendor_id
```

---

## Scalability Considerations

### Current Limitations

- Single PostgreSQL instance (no replication)
- No read replicas for reporting queries
- No connection pooling
- No caching layer (Redis)
- All services in single Docker host

### Horizontal Scaling Options

1. **Load Balancer** - Multiple frontend instances
2. **Connection Pooling** - PgBouncer for PostgreSQL
3. **Read Replicas** - Separate reporting DB
4. **Caching Layer** - Redis for frequently accessed data
5. **CDN** - CloudFlare for static assets
6. **Partitioning** - Shard time_entries by date

### High-Volume Scenario (1M+ time entries)

Recommended changes:
- Enable connection pooling (PgBouncer)
- Partition time_entries by worked_date
- Add full-text search index on tasks
- Cache frequently queried vendors/projects
- Implement pagination on list endpoints

---

## Security Architecture

### Network Security

**Development**: All ports exposed (for debugging)
**Production**:
- Only 80/443 exposed (nginx)
- Database only accessible internally or via proxy
- All other ports blocked

### Application Security

**Authentication**: JWT-based (GoTrue)
- Token expiry: 3600s (1 hour)
- Refresh tokens: 10s reuse interval
- Stored in localStorage (vulnerable to XSS)

**Authorization**: Role-based access control
- Role checked on frontend (routing guards)
- Should enforce on backend (RLS) - currently permissive

**Data Encryption**:
- In-transit: HTTPS (via nginx)
- At-rest: PostgreSQL encryption (via Supabase)

### Secrets Management

**Current Issues**:
- Admin user hardcoded in init script (phucsystem@gmail.com / abcd1234)
- JWT_SECRET & POSTGRES_PASSWORD in .env.example
- Supabase key visible in frontend code (acceptable for anon key)

**Production**: Use secrets manager (AWS Secrets Manager, HashiCorp Vault, 1Password)

---

## Disaster Recovery & Backup

### Backup Strategy

**Current**: Manual via Make command
```bash
make db-backup      # Creates backup_YYYYMMDD_HHMMSS.sql
make db-restore f=backup_file.sql  # Restores from backup
```

**Improvements Needed**:
- Automated daily backups
- Offsite storage (S3, GCS)
- Backup rotation policy (keep 30 days)
- Regular restore testing

### Disaster Recovery Scenarios

| Scenario | RTO | Recovery Steps |
|----------|-----|-----------------|
| Data corruption | 1 hour | Stop services, restore backup, verify |
| Service down | 15 min | docker-compose up --build |
| Data loss | 2 hours | Restore from S3 backup |
| Complete failure | 4 hours | Rebuild infrastructure, restore DB |

---

## Monitoring & Observability

### Current Monitoring

- Container health checks (PostgreSQL)
- Docker logs via `make logs` / `make logs-prod`
- Manual health checks: curl to endpoints

### Recommended Additions

1. **Application Monitoring**: New Relic, DataDog, or Scout
2. **Log Aggregation**: ELK Stack, Loki, or CloudWatch
3. **Error Tracking**: Sentry for frontend/backend errors
4. **Performance Tracing**: OpenTelemetry
5. **Metrics Dashboard**: Grafana with Prometheus

### Key Metrics to Track

- API response times (p50, p95, p99)
- Database query times
- Time entry creation success rate
- Vendor login frequency
- Error rate by endpoint
- Container resource usage (CPU, memory)
- PostgreSQL connection count

---

## Unresolved Architectural Questions

1. **Multi-Tenancy**: Should app support multiple companies/organizations?
2. **Real-Time Sync**: Should implement WebSocket subscriptions for live updates?
3. **Audit Logging**: Need immutable audit trail for compliance?
4. **Soft Deletes**: Should deleted data be recoverable?
5. **Caching Strategy**: Should implement Redis/in-memory caching?
6. **Rate Limiting**: Current nginx limits sufficient? Need API-level?
7. **API Versioning**: Should support multiple API versions?
8. **GraphQL**: Alternative to REST via PostgREST?
9. **Reporting Database**: Separate read-only DB for analytics?
10. **Vendor Availability**: Should track vendor capacity/availability?
