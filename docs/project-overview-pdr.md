# Project Overview & Product Development Requirements

**Last Updated**: 2025-12-20
**Status**: Active Development

---

## Executive Summary

Time Tracking App is a modern web application for tracking development vendor time by task and project. It provides vendors with intuitive time logging, administrators with comprehensive analytics and cost tracking (VND currency), and managers with detailed reporting capabilities. Built on React + TypeScript with Supabase backend, the application scales from single-vendor to multi-project enterprise scenarios.

---

## Project Purpose & Goals

### Primary Purpose
Enable development teams to:
- Track time spent on tasks and projects
- Calculate vendor costs by hourly rates
- Generate detailed time reports and analytics
- Manage vendor-project assignments and task allocation

### Key Goals
1. **Vendor Usability**: Simple, fast time logging interface (30-second entry)
2. **Administrative Oversight**: Comprehensive dashboard with real-time analytics
3. **Financial Tracking**: Accurate cost calculation in local currency (VND)
4. **Data Integrity**: PostgreSQL-backed, role-based access control
5. **Operational Flexibility**: Docker-based deployment (local dev → cloud production)

---

## Target Users & Use Cases

### Primary Users

| User Type | Role | Permissions | Use Cases |
|-----------|------|-------------|-----------|
| **Vendor** | Developer/Designer | Time entry CRUD, task view | Log daily hours, review personal entries, view assigned tasks |
| **Manager** | Team Lead | Vendor/project/task CRUD, reports view | Manage team vendors, review team analytics, approve time entries |
| **Admin** | System Owner | Full CRUD, settings, auth | Manage all entities, configure app, monitor system health |

### Primary Use Cases

**Vendor Workflows**:
1. Log work hours (5min): Select task → enter duration → save
2. Backdated entries: Log hours from past 2 days
3. Review personal time entries and weekly summary

**Manager Workflows**:
1. Dashboard analytics: View weekly worklog, task breakdown, hours/entries metrics
2. Cost analysis: Calculate vendor costs across date ranges
3. Project/vendor management: Assign vendors to projects, manage task allocation
4. CSV export: Download time data for external analysis

**Admin Workflows**:
1. System setup: Create vendors, projects, tasks
2. User management: Create managers/vendors, manage roles
3. Monitoring: View application health, database metrics

---

## Key Features & Functionality

### 1. Time Tracking Core
- **Flexible Time Entry**: Log hours in decimal format (0.25 to 24 hours)
- **Date Control**: Current date or up to 2 days in past (prevent future entries)
- **Task Assignment**: Vendor-specific task list with project context
- **Time Entry List**: Card-based display with edit/delete actions
- **Duration Display**: Seconds stored; displayed as "Xh Ym" format

### 2. Task Management
- **CRUD Operations**: Create, edit, delete tasks
- **Project Association**: Tasks linked to projects and vendors
- **Role-Filtered Display**: Vendors see only their tasks
- **Task Metadata**: Title, description, project, vendor, timestamps

### 3. Vendor Management
- **Profile Management**: Name, email, hourly rate
- **Project Assignment**: M2M relationship (vendor-projects bridge)
- **Task Count**: Quick visibility of assigned tasks
- **Rate Configuration**: Optional hourly billing rate for cost calculation

### 4. Project Management
- **Status Tracking**: Active/inactive status (enum)
- **Client Association**: Client name for billing/reference
- **Vendor Assignment**: Multiple vendors per project
- **Task Grouping**: Tasks grouped by project

### 5. Dashboard & Analytics
- **Recent Entries Tab**: Last 10 time entries with vendor, task, project, duration
- **Reports & Analytics Tab**:
  - Date range selector (This Week, This Month, Last Month, 2 Months Ago, Custom)
  - Filter by project/vendor
  - Weekly worklog chart (Recharts BarChart with 10h reference line)
  - Summary cards: Total hours, task count, entry count
  - Task breakdown table: Hours/task, entry count
  - CSV export functionality
- **Cost Analysis Tab**:
  - VND currency formatting
  - Vendor cost calculation (rate_per_hour × hours)
  - Total cost across filtered vendors
  - Cost breakdown table

### 6. Authentication & Authorization
- **Email/Password Auth**: Supabase GoTrue authentication
- **Role-Based Access Control**: Admin, Manager, Vendor roles
- **Session Management**: Auto-sync via Supabase session listener
- **Default Registration**: New signups default to 'vendor' role
- **Protected Routes**: Route guards based on user role

### 7. Multi-Environment Support
- **Development**: Full Supabase stack (PostgreSQL, PostgREST, Auth, Studio)
- **Production**: Self-hosted or Supabase-managed backend
- **Docker**: Separate dev/prod configurations
- **Hot Reload**: React dev server with instant feedback (dev)

---

## Technology Stack

### Frontend
- **React 18** - Component-based UI framework
- **TypeScript** - Type safety and developer experience
- **Vite** - Fast build tool and dev server
- **Tailwind CSS** - Utility-first styling
- **React Router** - Client-side routing
- **Recharts** - Data visualization
- **Material-UI** - Date picker components
- **Lucide React** - Icon library

### Backend
- **Supabase** - PostgreSQL + PostgREST + Auth + Studio
- **PostgreSQL 15** - Relational database
- **GoTrue** - JWT authentication service
- **PostgREST** - Auto-generated REST API

### Infrastructure
- **Docker** - Container orchestration
- **Nginx** - Reverse proxy and static file serving
- **Docker Compose** - Multi-container orchestration
- **GitHub Actions** - CI/CD automation

### Database
- **PostgreSQL 15** - Primary data store
- **5 Core Tables**: vendors, projects, vendor_projects, tasks, time_entries
- **1 View**: vendor_auth_users (auth integration)
- **9 Indexes**: Performance optimization for key queries
- **Triggers**: Auto-update timestamps

---

## Functional Requirements

### F1: Time Entry Management
- [x] Create time entry with: task, duration, date, description
- [x] Edit existing time entry (full fields)
- [x] Delete time entry (confirmation dialog)
- [x] List time entries (card-based, ordered by date DESC)
- [x] Filter time entries by date range, vendor, task
- [x] Vendor-scoped viewing (vendors see only their entries)

### F2: Task Management
- [x] Create task: title, description, project, vendor
- [x] Edit task: modify all fields
- [x] Delete task: with confirmation
- [x] List tasks: table view with vendor, project, creation date
- [x] Filter tasks by vendor (for vendors)
- [x] Disable vendor field for vendor role users

### F3: Vendor Management
- [x] Create vendor: name, email, hourly rate
- [x] Edit vendor: modify all fields
- [x] Delete vendor: cascade delete tasks/entries
- [x] List vendors: card display with project tags
- [x] Assign projects to vendors (M2M)

### F4: Project Management
- [x] Create project: name, client_name, description, status
- [x] Edit project: modify all fields
- [x] Delete project: cascade behavior for tasks
- [x] List projects: with status filter (active/inactive/all)
- [x] Status toggle: active ↔ inactive

### F5: Analytics & Reporting
- [x] Dashboard tab: Recent time entries (last 10)
- [x] Reports tab: Date range selector, weekly chart, task breakdown
- [x] Cost analysis tab: VND currency, vendor cost calculation
- [x] CSV export: Download filtered time data
- [x] Metrics: Total hours, task count, entry count

### F6: Authentication
- [x] Email/password login
- [x] User registration (defaults to vendor role)
- [x] Session persistence (Supabase listener)
- [x] Logout functionality
- [x] Protected routes (auth guard)

### F7: Role-Based Access Control
- [x] Admin → Full access (all pages, all operations)
- [x] Manager → Admin pages, vendor/project/task management
- [x] Vendor → LogWork, Tasks (own only), Dashboard view (own data)
- [x] Role-aware navigation (navbar adjusts based on role)
- [x] Field-level access control (vendor field disabled for vendors)

---

## Non-Functional Requirements

### NFR1: Performance
- **Page Load**: < 2s (interactive content)
- **Data Fetch**: < 500ms for typical queries
- **Chart Rendering**: < 1s for weekly analytics
- **Scroll Performance**: Smooth 60fps on modern browsers
- **Asset Caching**: 1-year cache for versioned assets
- **Database Indexes**: 9 indexes on high-query paths

### NFR2: Scalability
- **Concurrent Users**: Support 50+ simultaneous connections
- **Data Volume**: Handle 10,000+ time entries without degradation
- **Container-Based**: Horizontal scaling via Docker Compose
- **Database**: PostgreSQL connection pooling (optional)
- **API Rate Limiting**: 10 req/sec (API), 5 req/sec (Auth)

### NFR3: Security
- **Authentication**: Supabase JWT-based
- **Authorization**: Role-based access control + RLS policies
- **HTTPS Ready**: Production nginx config supports SSL/TLS
- **Security Headers**: X-Frame-Options, X-Content-Type-Options, X-XSS-Protection
- **Data Encryption**: PostgreSQL at-rest encryption (via Supabase)
- **CORS**: Configured for frontend-backend communication

### NFR4: Reliability
- **Availability**: 99.5% uptime target (dev: manual restart, prod: auto-restart)
- **Health Checks**: PostgreSQL health monitoring (10s intervals)
- **Backup Strategy**: DB backup via Make commands
- **Error Handling**: Try-catch in async operations, user-facing error messages
- **Data Persistence**: Persistent postgres_data volume

### NFR5: Maintainability
- **Code Organization**: Component-based architecture
- **TypeScript**: Strict mode enabled
- **Naming Conventions**: Consistent camelCase/PascalCase
- **Documentation**: Inline comments, README, migration scripts
- **Testing**: (Current gap: no test suite)
- **Logging**: Console.error for debugging

### NFR6: Usability
- **Responsive Design**: Mobile-first approach via Tailwind
- **Dark Mode**: Not implemented (future enhancement)
- **Accessibility**: Form labels, table semantics (limited ARIA)
- **Internationalization**: VND currency, Vietnamese-friendly UI
- **Offline Support**: Not implemented

### NFR7: Deployment
- **Development**: Single `make setup-dev` command
- **Production**: GitHub Actions automation
- **Containerization**: Multi-stage Docker builds
- **Configuration**: Environment variable injection
- **Database Migrations**: SQL-based version control

---

## User Stories

### US001: Vendor Logs Daily Time
> As a vendor, I want to log my work hours quickly so I can track my daily contribution.

**Acceptance Criteria**:
- [x] Navigate to LogWork page
- [x] Select task from dropdown (vendor's tasks only)
- [x] Enter duration in decimal hours (0.25 to 24)
- [x] Optionally set worked_date (current or past 2 days)
- [x] Add description (optional)
- [x] Submit → Entry created, list updates
- [x] See confirmation message

### US002: Manager Reviews Weekly Analytics
> As a manager, I want to see weekly time analytics to understand team workload.

**Acceptance Criteria**:
- [x] Navigate to Dashboard
- [x] Click "Reports & Analytics" tab
- [x] Select date range (This Week by default)
- [x] View weekly worklog chart with 10h reference line
- [x] See summary metrics (total hours, task count, entry count)
- [x] View task breakdown table
- [x] Filter by project/vendor (optional)
- [x] Export to CSV (optional)

### US003: Admin Calculates Project Costs
> As an admin, I want to calculate vendor costs for a project to track budget.

**Acceptance Criteria**:
- [x] Navigate to Dashboard
- [x] Click "Costs" tab
- [x] Select date range and project filter
- [x] View vendor costs in VND (rate × hours)
- [x] See total project cost
- [x] View detailed cost breakdown table

### US004: Manager Creates Project
> As a manager, I want to create a new project to organize vendor tasks.

**Acceptance Criteria**:
- [x] Navigate to Projects page
- [x] Click "Add Project" button
- [x] Fill form: name, client_name, status, description
- [x] Submit → Project created, list updates
- [x] Can assign vendors to project later

### US005: Vendor Logs Backdated Time
> As a vendor, I want to log time from previous days to account for missed entries.

**Acceptance Criteria**:
- [x] Navigate to LogWork page
- [x] Select task
- [x] Set worked_date to past 2 days (date picker)
- [x] Enter duration
- [x] Submit → Entry created with custom date
- [x] Time entry appears in correct date position

---

## Project Roadmap

### Phase 1: MVP (COMPLETED)
- [x] Basic time entry CRUD
- [x] Task/vendor/project management
- [x] Simple dashboard with recent entries
- [x] Authentication with roles
- [x] Docker dev/prod setup

### Phase 2: Analytics (IN PROGRESS)
- [x] Weekly worklog charts
- [x] Date range filtering
- [x] Cost analysis in VND
- [x] CSV export
- [ ] PDF report generation (planned)

### Phase 3: Enhancements (PLANNED)
- [ ] Real-time sync (Supabase subscriptions)
- [ ] Offline time logging (service worker)
- [ ] Dark mode
- [ ] Timer component (active time tracking)
- [ ] Bulk time entry import
- [ ] Advanced scheduling (vendor availability)

### Phase 4: Enterprise (FUTURE)
- [ ] Multi-tenant support
- [ ] Custom project billing rates
- [ ] Invoice generation
- [ ] Audit logging for compliance
- [ ] SAML/OAuth integrations

---

## Current Status

### Completed
- React frontend with routing & auth
- Supabase backend with migrations
- Full CRUD operations for all entities
- Dashboard with basic analytics
- Docker dev/prod setup
- GitHub Actions CI/CD (partial)

### In Progress
- Cost analysis refinement
- Chart improvements (Recharts)
- UI/UX polish (Dashboard tabs)

### Known Issues
1. **Timer Component**: Exists but unused/untested
2. **RLS Policies**: Development mode allows all authenticated access (needs vendor-scoped in production)
3. **Deployment Scripts**: prod-build.sh, prod-down.sh missing from CI/CD
4. **Testing**: No unit/integration tests
5. **Error Boundaries**: No React error boundaries
6. **Accessibility**: Limited ARIA labels and form accessibility

### Improvements Identified
1. Implement error boundaries for crash handling
2. Add comprehensive test suite (jest/vitest)
3. Optimize Bundle (code splitting, lazy loading)
4. Real-time updates via Supabase subscriptions
5. Enforce strict RLS policies in production
6. Add audit logging for compliance
7. Implement soft deletes for data recovery
8. Add timer for active time tracking
9. Support PDF export for reports
10. Implement dark mode

---

## Success Metrics

| Metric | Target | Current | Status |
|--------|--------|---------|--------|
| Page Load Time | < 2s | ~1.5s | ✓ |
| Time Entry Creation | < 30s | ~20s | ✓ |
| Dashboard Load | < 1s | ~0.8s | ✓ |
| Test Coverage | 80%+ | 0% | ✗ |
| Type Safety | 100% strict | ~90% | Improving |
| Accessibility (WCAG) | AA | Partial | To do |
| Uptime (Prod) | 99.5% | N/A | To monitor |

---

## Dependencies & Constraints

### Technical Constraints
- Requires Docker & Docker Compose for local development
- Depends on Supabase (managed or self-hosted)
- Node.js 18+ for frontend
- PostgreSQL 15+ for database

### Business Constraints
- VND currency hardcoded (not i18n)
- Admin email hardcoded in init script
- Development DB password is insecure example value
- RLS policies disabled in development (security concern)

### Timeline Constraints
- MVP delivered (2025-12-20)
- No fixed deadline for Phase 3
- Maintenance mode until Phase 3 starts

---

## Unresolved Questions

1. **Timer Component**: Should Timer be active? Is it meant for running timers or just stopping/pausing?
2. **Production RLS**: What granularity should vendor-scoped RLS have? Can managers see all vendor data or only assigned vendors?
3. **PDF Export**: Is PDF report generation planned for reports tab?
4. **Mobile Support**: Is mobile-first required, or tablet/desktop only?
5. **Offline Sync**: Should vendor time entries sync when offline, or require live connection?
6. **Multi-Company**: Can single instance serve multiple companies (multi-tenant), or single-company only?
7. **Audit Trail**: Should deleted time entries be recoverable? Need soft deletes?
8. **Vendor Rates**: Should rates be per-project (different rate per project) or global per vendor?
9. **Notifications**: Should vendors be notified of pending time entry approvals?
10. **Integrations**: Should integrate with Slack, email, or external time tracking tools?
