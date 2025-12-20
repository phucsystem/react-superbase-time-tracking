# Codebase Summary

**Last Updated**: 2025-12-20
**Total Files**: 66 | **Total Tokens**: 96,547 | **Total Chars**: 343,476

---

## Directory Structure

```
react-superbase-time-tracking/
├── web-ui/                           # React TypeScript frontend application
│   ├── src/
│   │   ├── pages/                    # 6 page components (Dashboard, Tasks, LogWork, Vendors, Projects, Auth)
│   │   ├── components/               # 11 reusable UI components (Forms, Lists, Navbar)
│   │   ├── hooks/                    # Custom React hooks (useAuth with context)
│   │   ├── utils/                    # Supabase client configuration
│   │   ├── types/                    # TypeScript interfaces
│   │   ├── App.tsx                   # Main router & auth wrapper
│   │   ├── main.tsx                  # React entry point
│   │   └── index.css                 # Tailwind CSS globals
│   ├── public/                       # Static assets
│   ├── Dockerfile.dev                # Development Docker build
│   ├── Dockerfile.prod               # Production multi-stage build
│   ├── vite.config.ts                # Vite dev server (port 5173)
│   ├── tsconfig.json                 # TypeScript strict mode
│   ├── tailwind.config.js            # Tailwind CSS config
│   ├── postcss.config.js             # PostCSS config
│   ├── package.json                  # Dependencies & scripts
│   └── nginx.conf                    # SPA fallback config
│
├── supabase/                         # Backend configuration
│   ├── config.toml                   # Supabase CLI settings
│   ├── init.sql                      # Legacy database setup
│   ├── migrations/                   # Database migration files (4 total)
│   ├── backup/
│   │   ├── seed.sql                  # Vendor/task/time entry seed data
│   │   ├── seed_projects.sql         # Project & vendor-project seed data
│   │   ├── migration_tracker.sql     # Migration tracking table
│   │   └── scripts/
│   │       └── migrate.sh            # Database migration management utility
│   └── README.md                     # Database documentation
│
├── nginx/                            # Reverse proxy configuration
│   ├── nginx.conf                    # Development proxy settings
│   └── nginx.prod.conf               # Production proxy with SSL, rate limiting, security headers
│
├── .github/
│   └── workflows/
│       └── deploy-prod.yml           # GitHub Actions CI/CD pipeline
│
├── scripts/
│   └── init-admin-user.js            # Admin user initialization
│
├── docker-compose.yml                # Development stack (7 services)
├── docker-compose.prod.yml           # Production stack (7 services)
├── Makefile                          # Convenience operational commands
├── .env.example                      # Development environment template
└── README.md                         # Project overview & quick start
```

---

## Frontend Architecture

### Tech Stack
- **React 18.3.1** - UI framework
- **TypeScript 5.8.3** - Type safety
- **Vite 5.0.8** - Build tool & dev server
- **Tailwind CSS 3.4.0** - Utility-first styling
- **React Router DOM 6.30.1** - Client-side routing
- **Supabase JS 2.39.0** - Backend integration
- **Recharts 2.15.3** - Data visualization
- **Material-UI 7.1.0 + date-pickers 8.5.0** - Date picker components
- **Lucide React 0.312.0** - Icon library
- **date-fns 3.6.0** - Date utilities

### Page Components (6 files)

| Page | Path | Access | Purpose |
|------|------|--------|---------|
| **Dashboard** | `src/pages/Dashboard.tsx` | Admin, Manager | Multi-tab hub: Recent entries, reports/analytics, cost analysis (VND currency) |
| **LogWork** | `src/pages/LogWork.tsx` | All | Vendor time entry logging interface |
| **Tasks** | `src/pages/Tasks.tsx` | All | CRUD for tasks; role-filtered display |
| **Vendors** | `src/pages/Vendors.tsx` | Admin, Manager | Manage vendors with project associations |
| **Projects** | `src/pages/Projects.tsx` | Admin, Manager | CRUD for projects; status filtering |
| **Login/Register** | `src/pages/Login.tsx`, `Register.tsx` | Public | Email/password authentication |

### Core Components (11 files)

| Component | Type | Purpose |
|-----------|------|---------|
| **Navbar** | Layout | Navigation with role-aware menu |
| **TaskForm** | Form Modal | Create/edit tasks |
| **TaskList** | List | Table display with edit/delete actions |
| **LogWorkForm** | Form Modal | Log work hours with date picker |
| **LogWorkList** | List | Card-based time entry display |
| **ProjectForm** | Form Modal | Create/edit projects |
| **ProjectList** | List | Project display with status toggle |
| **VendorForm** | Form Modal | Create/edit vendors |
| **VendorList** | List | Vendor display with project tags |
| **RecentEntries** | List | Compact recent time entries |
| **Timer** | Utility | Timer component (exists; usage unclear) |

### State Management

**Global State** (`useAuth` context hook):
- User authentication object with `user_metadata.role`
- Methods: `signIn()`, `signUp()`, `signOut()`
- Auto-signup default role: `'vendor'`
- Supabase session listener for auto-sync

**Page-Level State** (useState):
- Lists (tasks, vendors, projects, time entries)
- Form visibility & editing state
- Filters (date range, vendor, project, status)
- Loading states

### Type Definitions (`src/types/index.ts`)

```typescript
Project {
  id: UUID, name, client_name, status ('active'|'inactive'),
  description?, created_at, updated_at
}

Vendor {
  id: UUID, name, email, rate_per_hour?, created_at, updated_at, projects?
}

VendorProject {
  id: UUID, vendor_id, project_id, created_at
}

Task {
  id: UUID, title, description?, project_id?, vendor_id,
  created_at, updated_at
}

TimeEntry {
  id: UUID, task_id, vendor_id, start_time, end_time?, duration?,
  worked_date?, description?, created_at, updated_at
}

TimeReport {
  task: Task, total_duration: number, entries: TimeEntry[]
}
```

### Routing & Authentication (`src/App.tsx`)

**Public Routes**:
- `/login` - Login page
- `/register` - Registration page

**Protected Routes** (authenticated):
- `/` - DefaultRoute (redirects based on role)
- `/tasks` - Tasks page
- `/log-work` - LogWork page

**Admin/Manager Routes** (role-based):
- `/dashboard` - Reports & analytics
- `/vendors` - Vendor management
- `/projects` - Project management

### Key Features

**Time Tracking**:
- Log hours in decimal format (0.25 to 24 hours/entry)
- Date picker: current date or up to 2 days past
- Duration stored in seconds; displayed as "Xh Ym"
- Worked date field for backdated entries

**Dashboard Analytics**:
- Tab 1: Last 10 time entries
- Tab 2: Date range selector, weekly worklog chart (Recharts), task breakdown, CSV export
- Tab 3: Cost analysis with VND formatting

**Cascading Dropdowns**:
- Vendor selection triggers project fetch
- Project selection updates available tasks

**Vendor-Scoped Data**:
- Vendors see only their tasks/entries
- Disabled fields lock vendor selection to current user

---

## Backend Architecture

### Supabase Stack
- **PostgreSQL 15** - Database (port 54322)
- **PostgREST v11.2.2** - Auto-generated REST API (port 54320)
- **GoTrue v2.132.3** - JWT authentication (port 54321)
- **Supabase Studio** - Database UI (port 54323)

### Database Tables (5 core + 1 view + 1 tracking)

| Table | Rows | Purpose |
|-------|------|---------|
| **vendors** | ~3 | Vendor info with hourly rates |
| **projects** | ~4 | Project info with status & client |
| **vendor_projects** | ~6 | M2M bridge for vendor-project relationships |
| **tasks** | ~4 | Tasks linked to vendors & projects |
| **time_entries** | ~5 | Time tracking entries with durations |
| **vendor_auth_users** | View | Read-only: Auth users filtered to vendors |
| **migrations** | Tracker | Applied migration history |

### Database Relationships

```
vendors (1:N)─→ tasks
vendors (1:N)─→ time_entries
vendors (M:M)─→ projects (via vendor_projects)
projects (1:N)─→ tasks
tasks (1:N)─→ time_entries
```

### Indexes (9 total)
1. `vendors.email` (unique, lookup)
2. `projects.status` (status filtering)
3. `vendor_projects.vendor_id`
4. `vendor_projects.project_id`
5. `tasks.vendor_id`
6. `tasks.project_id`
7. `time_entries.task_id`
8. `time_entries.vendor_id`
9. `time_entries.start_time` (time range queries)

### Triggers & Functions

**update_updated_at_column()** function:
- Auto-updates `updated_at` timestamp on INSERT/UPDATE
- Applied to: vendors, projects, tasks, time_entries

### Migration History

| File | Purpose |
|------|---------|
| `001_initial_schema.sql` | Core tables, triggers, indexes |
| `002_projects_and_vendor_updates.sql` | Projects table, vendor_projects bridge, project_id FK |
| `003_create_vendor_auth_users_view.sql` | Vendor auth view |
| `004_add_worked_date_to_time_entries.sql` | worked_date column addition |

### Row Level Security (RLS)

**Status**: Disabled in development; policies created for authenticated access

**Development Policies**: "Allow all operations for authenticated users"

**Production**: Implement vendor-scoped RLS (vendor can only access own data)

### Supabase Configuration (config.toml)

**API**: Port 54321, max_rows: 1000, schemas exposed: public, storage, graphql_public
**Database**: PostgreSQL 15, port 54322, shadow DB port 54320
**Auth**: Enabled, JWT expiry 3600s, token rotation enabled, signup enabled
**Studio**: Port 54323
**Email Testing**: Inbucket port 54324

---

## Infrastructure & Deployment

### Docker Services (7 containers)

| Service | Image | Port | Purpose |
|---------|-------|------|---------|
| **nginx** | nginx:alpine | 3000 | Reverse proxy, API routing |
| **app-dev** | node:18-alpine | 5173 | React dev server (dev only) |
| **app-prod** | nginx:alpine | 8888 | Production app server |
| **supabase-db** | postgres:15 | 54322 | PostgreSQL database |
| **supabase-rest** | postgrest:v11.2.2 | 54320 | PostgREST API |
| **supabase-auth** | supabase/gotrue:v2.132.3 | 54321 | Auth service |
| **supabase-studio** | supabase/studio | 54323 | Database UI |

### Development Environment (`docker-compose.yml`)

**Features**:
- Hot reload via volume mounts (./web-ui:/app, excluding node_modules)
- PostgreSQL health checks (10s interval, 5 retries)
- Service dependencies: app waits for DB health
- Persistent postgres_data volume

**Port Mapping**:
- Nginx: 3002:3000
- React Dev: 5173:5173
- PostgreSQL: 54322:5432
- PostgREST: 54320:3000
- Auth: 54321:9999
- Studio: 54323:3000

### Production Environment (`docker-compose.prod.yml`)

**Differences**:
- Multi-stage Docker builds (node → nginx)
- Environment variables injected at build time
- Restart policy: unless-stopped
- SSL certificate mounting ready
- Health checks on all services
- Gzip compression enabled
- Rate limiting configured
- Security headers applied

**Port Mapping**:
- Nginx HTTP: 3002:80
- Nginx HTTPS: 443:443
- React (via nginx): 8888:8888
- PostgreSQL: 5432:5432

### Build Configurations

**Development** (`web-ui/Dockerfile.dev`):
```dockerfile
FROM node:18-alpine
WORKDIR /app
COPY package*.json ./
RUN npm install
COPY . .
EXPOSE 5173
CMD ["npm", "run", "dev", "--", "--host", "0.0.0.0"]
```

**Production** (`web-ui/Dockerfile.prod`):
```dockerfile
# Stage 1: Build
FROM node:18-alpine AS builder
# ... build steps with build-time env vars injection

# Stage 2: Runtime (minimal nginx)
FROM nginx:alpine
COPY --from=builder /app/dist /usr/share/nginx/html
EXPOSE 8888
HEALTHCHECK --interval=30s --timeout=3s ...
```

### Nginx Configuration

**Development** (`nginx/nginx.conf`):
- `/api/rest/v1/*` → PostgREST:3000
- `/api/auth/v1/*` → Auth:9999
- `/*` → Frontend:5173

**Production** (`nginx/nginx.prod.conf`):
- Same routing plus:
- Gzip compression (1KB minimum)
- Security headers (X-Frame-Options, X-Content-Type-Options, X-XSS-Protection)
- Rate limiting (10 req/sec API, 5 req/sec Auth)
- 1-year cache for versioned assets
- SSL/TLS ready (commented HTTPS block)

### Environment Variables

**Development** (`.env`):
```env
VITE_SUPABASE_URL=http://localhost:54320
VITE_SUPABASE_ANON_KEY=[JWT]
JWT_SECRET=super-secret-jwt-token-32+ chars
POSTGRES_PASSWORD=postgres
SITE_URL=localhost:80
```

**Production** (`.env.production`):
```env
VITE_SUPABASE_URL=https://your-project.supabase.co
VITE_SUPABASE_ANON_KEY=your_production_key
JWT_SECRET=secure-32+ chars
POSTGRES_PASSWORD=secure_password
SITE_URL=https://yourdomain.com
SMTP_*=email configuration
```

### Makefile Commands

**Development**:
- `make dev` - Start dev services
- `make dev-build` - Build & start
- `make logs` - Follow logs

**Production**:
- `make prod` - Start production
- `make prod-build` - Build & start
- `make logs-prod` - Follow prod logs

**Utilities**:
- `make setup-dev` - Copy .env.example → .env, build
- `make clean` - Remove all Docker resources
- `make db-reset` - Remove postgres volume
- `make db-backup` - PostgreSQL dump
- `make db-restore f=backup.sql` - Restore from backup
- `make init-admin-user` - Create admin user

### GitHub Actions CI/CD (`.github/workflows/deploy-prod.yml`)

**Trigger**: Manual (`workflow_dispatch`) or push to main

**Pipeline**:
1. Checkout code
2. Setup Node.js 18
3. Install dependencies (npm ci)
4. Database backup
5. Bring down production
6. Build & deploy production

**Issues**: Referenced scripts (prod-build.sh, prod-down.sh, db-backup.sh) not found

### Deployment Architecture

```
Host Machine (Docker)
├── Nginx (port 3002/3000)
│   ├── /api/rest/v1/* → PostgREST
│   ├── /api/auth/v1/* → GoTrue
│   └── /* → Frontend
├── PostgreSQL (port 54322)
│   └── postgres_data volume
├── PostgREST (port 54320)
├── GoTrue Auth (port 54321)
└── Studio (port 54323)
```

---

## Key Patterns & Best Practices

1. **Separation of Concerns**: Pages fetch data, components render
2. **Context for Global State**: Auth state isolated in custom hook
3. **Controlled Components**: Forms use state with onChange handlers
4. **Role-Based Rendering**: Conditional navigation & field disabling
5. **Responsive Tables**: Horizontal scroll on mobile
6. **Date Utilities**: Consistent date-fns usage
7. **Currency Formatting**: Intl.NumberFormat for VND
8. **Loading States**: Disabled buttons during async
9. **Nested Data Queries**: Leverage Supabase nested select
10. **Cascading Dropdowns**: Vendor selection triggers project fetch

---

## Code Metrics

- **Total Components**: 11 (pages: 6, components: 5 + Navbar + Timer)
- **Total TSX/TS Files**: 23
- **TypeScript Interfaces**: 6 (Project, Vendor, Task, TimeEntry, VendorProject, TimeReport)
- **Dependencies**: 16 direct, ~50+ transitive
- **Estimated LOC**: ~2,500

---

## Unresolved Questions

1. **Timer Component**: Is Timer.tsx actively used? Current implementation unclear.
2. **Supabase Proxy**: How is empty anon key handled by backend proxy?
3. **Real-Time Sync**: Are there Supabase subscriptions for real-time updates?
4. **Deployment Scripts**: Where are prod-build.sh, prod-down.sh, db-backup.sh?
5. **SSL Setup**: How are certificates configured in production?
6. **RLS in Production**: Should implement vendor-scoped access instead of all-authenticated.
7. **Testing**: No test files found; jest/vitest setup absent.
8. **Error Boundaries**: No React error boundaries implemented.
9. **Code Splitting**: No dynamic imports; all components bundled.
10. **Audit Trail**: No audit logging for compliance tracking.
