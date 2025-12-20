# Database & Backend Structure Report
**Time Tracking App - Supabase Configuration**

**Date:** December 20, 2025  
**Timezone:** Australia/Melbourne  
**Scope:** supabase/ directory analysis

---

## Executive Summary

Time Tracking App uses Supabase as the backend with PostgreSQL database. The schema implements a vendor-based time tracking system with projects, tasks, and time entries. Database uses migrations for version control and includes seed data for development.

---

## Directory Structure

```
supabase/
├── README.md                           # Documentation
├── config.toml                         # Supabase CLI configuration
├── init.sql                            # Legacy database setup
├── backup/
│   ├── seed.sql                        # Vendor/task/time entry seed data
│   ├── seed_projects.sql               # Project and vendor-project seed data
│   ├── migration_tracker.sql           # Migration tracking table
│   ├── migrations/
│   │   ├── 001_initial_schema.sql      # Core tables: vendors, tasks, time_entries
│   │   ├── 002_projects_and_vendor_updates.sql  # Projects & vendor-project bridge
│   │   ├── 003_create_vendor_auth_users_view.sql # Auth integration view
│   │   └── 004_add_worked_date_to_time_entries.sql # Timestamp enhancement
│   └── scripts/
│       └── migrate.sh                  # Migration management utility
```

---

## Database Tables & Schema

### 1. **vendors** Table
Stores vendor/developer information with hourly rates.

| Column | Type | Constraints | Notes |
|--------|------|-------------|-------|
| id | UUID | PRIMARY KEY, DEFAULT gen_random_uuid() | Unique identifier |
| name | VARCHAR(255) | NOT NULL | Vendor name |
| email | VARCHAR(255) | UNIQUE, NOT NULL | Unique email for vendor |
| rate_per_hour | DECIMAL(10,2) | nullable | Hourly billing rate |
| created_at | TIMESTAMP WITH TIME ZONE | DEFAULT NOW() | Creation timestamp |
| updated_at | TIMESTAMP WITH TIME ZONE | DEFAULT NOW() | Last update timestamp |

**Indexes:**
- `idx_vendors_email` on email (unique lookups)

**Relationships:**
- One-to-many with `tasks`
- One-to-many with `time_entries`
- Many-to-many with `projects` (via `vendor_projects`)

---

### 2. **projects** Table
Stores project information with client names and status.

| Column | Type | Constraints | Notes |
|--------|------|-------------|-------|
| id | UUID | PRIMARY KEY, DEFAULT gen_random_uuid() | Unique identifier |
| name | VARCHAR(255) | NOT NULL | Project name |
| client_name | VARCHAR(255) | NOT NULL | Client/organization name |
| status | VARCHAR(20) | DEFAULT 'active', CHECK IN ('active', 'inactive') | Project status |
| description | TEXT | nullable | Project description |
| created_at | TIMESTAMP WITH TIME ZONE | DEFAULT NOW() | Creation timestamp |
| updated_at | TIMESTAMP WITH TIME ZONE | DEFAULT NOW() | Last update timestamp |

**Indexes:**
- `idx_projects_status` on status (status filtering)

**Relationships:**
- One-to-many with `tasks`
- Many-to-many with `vendors` (via `vendor_projects`)

---

### 3. **vendor_projects** Table
Bridge table for many-to-many relationship between vendors and projects.

| Column | Type | Constraints | Notes |
|--------|------|-------------|-------|
| id | UUID | PRIMARY KEY, DEFAULT gen_random_uuid() | Unique identifier |
| vendor_id | UUID | FOREIGN KEY, ON DELETE CASCADE | Reference to vendors |
| project_id | UUID | FOREIGN KEY, ON DELETE CASCADE | Reference to projects |
| created_at | TIMESTAMP WITH TIME ZONE | DEFAULT NOW() | Creation timestamp |
| | | UNIQUE(vendor_id, project_id) | Prevent duplicate assignments |

**Indexes:**
- `idx_vendor_projects_vendor_id` on vendor_id
- `idx_vendor_projects_project_id` on project_id

**Relationships:**
- Many-to-one with `vendors`
- Many-to-one with `projects`

---

### 4. **tasks** Table
Stores task information linked to projects and vendors.

| Column | Type | Constraints | Notes |
|--------|------|-------------|-------|
| id | UUID | PRIMARY KEY, DEFAULT gen_random_uuid() | Unique identifier |
| title | VARCHAR(255) | NOT NULL | Task title |
| description | TEXT | nullable | Task description |
| project | VARCHAR(255) | nullable | Legacy field - kept for backward compatibility |
| project_id | UUID | FOREIGN KEY, ON DELETE SET NULL | Reference to projects |
| vendor_id | UUID | FOREIGN KEY, ON DELETE CASCADE | Reference to vendors |
| created_at | TIMESTAMP WITH TIME ZONE | DEFAULT NOW() | Creation timestamp |
| updated_at | TIMESTAMP WITH TIME ZONE | DEFAULT NOW() | Last update timestamp |

**Indexes:**
- `idx_tasks_vendor_id` on vendor_id (vendor filtering)
- `idx_tasks_project_id` on project_id (project filtering)

**Relationships:**
- Many-to-one with `vendors` (task owner)
- Many-to-one with `projects`
- One-to-many with `time_entries`

---

### 5. **time_entries** Table
Stores time tracking entries with start/end times and calculated durations.

| Column | Type | Constraints | Notes |
|--------|------|-------------|-------|
| id | UUID | PRIMARY KEY, DEFAULT gen_random_uuid() | Unique identifier |
| task_id | UUID | FOREIGN KEY, ON DELETE CASCADE | Reference to tasks |
| vendor_id | UUID | FOREIGN KEY, ON DELETE CASCADE | Reference to vendors |
| start_time | TIMESTAMP WITH TIME ZONE | NOT NULL | Work start time |
| end_time | TIMESTAMP WITH TIME ZONE | nullable | Work end time |
| duration | INTEGER | nullable | Duration in seconds |
| worked_date | DATE | nullable | Date of work (added in migration 004) |
| description | TEXT | nullable | Work description |
| created_at | TIMESTAMP WITH TIME ZONE | DEFAULT NOW() | Creation timestamp |
| updated_at | TIMESTAMP WITH TIME ZONE | DEFAULT NOW() | Last update timestamp |

**Indexes:**
- `idx_time_entries_task_id` on task_id
- `idx_time_entries_vendor_id` on vendor_id
- `idx_time_entries_start_time` on start_time (time range queries)

**Relationships:**
- Many-to-one with `tasks`
- Many-to-one with `vendors`

---

### 6. **vendor_auth_users** View (Migration 003)
Read-only view connecting Supabase Auth users with vendor role to auth.users table.

```sql
CREATE OR REPLACE VIEW public.vendor_auth_users AS
SELECT id, email, raw_user_meta_data
FROM auth.users
WHERE (raw_user_meta_data->>'role') = 'vendor';
```

**Purpose:** Enables vendor selection in UI from authenticated users

**Relationships:**
- Many-to-one with auth.users (filtered by role='vendor')

---

### 7. **migrations** Table (Migration Tracker)
Tracks applied migrations for version control.

| Column | Type | Constraints | Notes |
|--------|------|-------------|-------|
| id | SERIAL | PRIMARY KEY | Auto-increment ID |
| filename | VARCHAR(255) | UNIQUE, NOT NULL | Migration filename |
| applied_at | TIMESTAMP WITH TIME ZONE | DEFAULT NOW() | Application timestamp |
| checksum | VARCHAR(64) | nullable | Optional checksum verification |

**Migrations Tracked:**
- `001_initial_schema.sql`
- `002_projects_and_vendor_updates.sql`

---

## Database Functions & Triggers

### update_updated_at_column() Function
Automatically updates `updated_at` timestamp on record modification.

```sql
CREATE OR REPLACE FUNCTION update_updated_at_column()
RETURNS TRIGGER AS $$
BEGIN
    NEW.updated_at = NOW();
    RETURN NEW;
END;
$$ language 'plpgsql';
```

**Applied To:**
- `update_vendors_updated_at` trigger on `vendors` table
- `update_projects_updated_at` trigger on `projects` table
- `update_tasks_updated_at` trigger on `tasks` table
- `update_time_entries_updated_at` trigger on `time_entries` table

---

## Database Extensions

| Extension | Purpose |
|-----------|---------|
| `uuid-ossp` | UUID generation (gen_random_uuid) |
| `pgcrypto` | Cryptographic functions |

---

## Row Level Security (RLS) Policy

**Status:** RLS DISABLED for development, policies created for authenticated access

**Policies Applied:**
- Vendors: "Allow all operations for authenticated users"
- Tasks: "Allow all operations for authenticated users"
- Time_entries: "Allow all operations for authenticated users"
- Projects: "Allow all operations for authenticated users"
- Vendor_projects: "Allow all operations for authenticated users"

*Note: In production, implement more restrictive RLS policies based on user roles.*

---

## PostgreSQL Roles

Configured for Supabase PostgREST API:

| Role | Type | Permissions |
|------|------|-------------|
| anon | NOLOGIN | Read-only access to public schema |
| authenticated | NOLOGIN | Full access to public schema |
| service_role | NOLOGIN | Full administrative access |
| postgres | | Super user (development) |

---

## Migration History

### Migration 001: Initial Schema (001_initial_schema.sql)
- Creates `vendors` table
- Creates `tasks` table with project string field
- Creates `time_entries` table
- Sets up update_at triggers for all tables
- Creates performance indexes
- Enables RLS

### Migration 002: Projects & Vendor Updates (002_projects_and_vendor_updates.sql)
- Creates `projects` table with status enum (active/inactive)
- Creates `vendor_projects` bridge table for many-to-many relationships
- Adds `project_id` foreign key to `tasks` table
- Maintains backward compatibility with legacy `project` string field
- Creates indexes for vendor-project relationships
- Enables RLS on new tables

### Migration 003: Vendor Auth Users View (003_create_vendor_auth_users_view.sql)
- Creates read-only view `vendor_auth_users` for UI integration
- Filters auth.users table to show only users with role='vendor'
- Grants select permissions to anon and authenticated roles

### Migration 004: Add Worked Date (004_add_worked_date_to_time_entries.sql)
- Adds `worked_date` DATE column to time_entries table
- Backfills existing records with date from created_at

---

## Seed Data

### Vendors (3 sample records)
| ID | Name | Email | Rate/Hour |
|----|------|-------|-----------|
| 550e8400-e29b-41d4-a716-446655440000 | John Developer | john@example.com | $75.00 |
| 550e8400-e29b-41d4-a716-446655440001 | Jane Designer | jane@example.com | $60.00 |
| 550e8400-e29b-41d4-a716-446655440002 | Bob Consultant | bob@example.com | $90.00 |

### Projects (4 sample records)
| ID | Name | Client | Status | Description |
|----|------|--------|--------|-------------|
| 770e8400-e29b-41d4-a716-446655440000 | E-commerce Platform | TechCorp Inc | active | Building modern e-commerce |
| 770e8400-e29b-41d4-a716-446655440001 | Mobile App Development | StartupXYZ | active | iOS and Android application |
| 770e8400-e29b-41d4-a716-446655440002 | Legacy System Migration | BigBusiness LLC | inactive | Cloud migration project |
| 770e8400-e29b-41d4-a716-446655440003 | Data Analytics Dashboard | DataCorp | active | Real-time analytics/reporting |

### Vendor-Project Assignments (6 mappings)
- John Developer → E-commerce Platform, Mobile App Development
- Jane Designer → E-commerce Platform, Data Analytics Dashboard
- Bob Consultant → Legacy System Migration, Data Analytics Dashboard

### Tasks (4 sample records)
- Frontend Development (E-commerce) → John Developer
- API Integration (E-commerce) → John Developer
- UI/UX Design (Mobile App) → Jane Designer
- Database Optimization (Legacy Migration) → Bob Consultant

### Time Entries (5 sample records)
Sample tracking entries spanning January 15-17, 2024 with durations from 3.5 to 4 hours each.

---

## Supabase Configuration (config.toml)

### API Configuration
- **Port:** 54321
- **Max Rows:** 1000 (prevents oversized responses)
- **Schemas Exposed:** public, storage, graphql_public

### Database Configuration
- **Port:** 54322
- **Major Version:** PostgreSQL 15
- **Shadow Database Port:** 54320
- **Connection Pooler:** Disabled (transaction mode available)

### Authentication Configuration
- **Enabled:** true
- **Site URL:** http://127.0.0.1:3000
- **JWT Expiry:** 3600 seconds (1 hour)
- **Token Rotation:** Enabled with 10-second reuse interval
- **Signup:** Enabled (email & SMS)
- **Email Confirmations:** Disabled (development)

### Studio Configuration
- **Port:** 54323
- **Database Manager UI:** Available for schema/data management

### Email Testing (Inbucket)
- **Port:** 54324
- **Purpose:** Development email testing without sending

### Storage Configuration
- **File Size Limit:** 50 MiB

---

## Database Relationships ER Diagram

```
┌─────────────────────────────────────────────┐
│            VENDORS                           │
├──────────────────────────────────────────────┤
│ id (PK, UUID)                               │
│ name (VARCHAR)                              │
│ email (VARCHAR, UNIQUE)                     │
│ rate_per_hour (DECIMAL)                     │
│ created_at, updated_at (TIMESTAMP)          │
└────────────────┬────────────────────────────┘
                 │
        ┌────────┴────────┬───────────────────┐
        │                 │                   │
        │1:N              │1:N                │M:M
        │                 │                   │
     TASKS         TIME_ENTRIES       VENDOR_PROJECTS
        │                 │                   │
        │                 │                   │
        ▼                 ▼                   │
   TASKS Table       TIME_ENTRIES Table      │
   ├─ id (PK)        ├─ id (PK)              │
   ├─ title          ├─ task_id (FK)         │
   ├─ vendor_id (FK)─┼─ vendor_id (FK)───┐   │
   ├─ project_id (FK)├─ start_time       │   │
   └─ ...            ├─ end_time         │   │
                     ├─ duration         │   │
                     └─ ...              │   │
                                         │   │
                    ┌────────────────────┘   │
                    │                        │
                    │                        │
    ┌───────────────────────────────────┐  │
    │         PROJECTS                   │  │
    ├────────────────────────────────────┤  │
    │ id (PK, UUID)                      │  │
    │ name (VARCHAR)                     │  │
    │ client_name (VARCHAR)              │──┘
    │ status (VARCHAR)                   │
    │ description (TEXT)                 │
    │ created_at, updated_at (TIMESTAMP) │
    └────────────────────────────────────┘
            ▲
            │ 1:N (via project_id)
            │
       ┌────┴──────────────────┐
       │                       │
    TASKS              (project_id FK)
```

---

## Data Integrity Constraints

| Table | Constraint | Impact |
|-------|-----------|---------|
| vendors | email UNIQUE | Prevents duplicate vendor emails |
| vendor_projects | UNIQUE(vendor_id, project_id) | Prevents duplicate assignments |
| tasks | project_id ON DELETE SET NULL | Orphaned tasks if project deleted |
| tasks | vendor_id ON DELETE CASCADE | Delete tasks if vendor deleted |
| time_entries | task_id ON DELETE CASCADE | Delete entries if task deleted |
| time_entries | vendor_id ON DELETE CASCADE | Delete entries if vendor deleted |
| vendor_projects | vendor_id ON DELETE CASCADE | Delete assignments if vendor deleted |
| vendor_projects | project_id ON DELETE CASCADE | Delete assignments if project deleted |

---

## Performance Considerations

**Indexes (9 total):**
1. vendors.email - Fast vendor lookups by email
2. projects.status - Filter by active/inactive status
3. vendor_projects.vendor_id - Find projects for vendor
4. vendor_projects.project_id - Find vendors for project
5. tasks.vendor_id - Find tasks by vendor
6. tasks.project_id - Find tasks by project
7. time_entries.task_id - Find entries by task
8. time_entries.vendor_id - Find entries by vendor
9. time_entries.start_time - Time range queries for reporting

**Query Optimization Recommendations:**
- Add index on `time_entries.worked_date` for date-based reporting
- Add compound index on `(vendor_id, worked_date)` for vendor time reports
- Consider partial indexes on `tasks(vendor_id)` WHERE status='active'
- Monitor N+1 queries when fetching vendor → projects → tasks

---

## Migration Management Script

**Location:** `supabase/backup/scripts/migrate.sh`

**Commands:**
```bash
./migrate.sh status          # Show migration status
./migrate.sh pending         # Run all pending migrations
./migrate.sh apply <file>    # Apply specific migration
./migrate.sh list            # List all available migrations
```

**Features:**
- Tracks applied migrations in database
- Color-coded output
- Prevents duplicate migration execution
- Error handling and logging

---

## Development Database Setup

**Local Development Ports:**
- PostgreSQL: localhost:54322
- Supabase API: localhost:54321
- Supabase Studio: localhost:54323
- Email Testing (Inbucket): localhost:54324

**Initialization Order:**
1. init.sql (legacy, basic setup)
2. migrations/001_initial_schema.sql
3. seed.sql (vendors, tasks, time_entries)
4. seed_projects.sql (projects, vendor-project assignments)

---

## Production Deployment Checklist

- [ ] Run migrations in order
- [ ] Implement strict RLS policies (not all authenticated can access all data)
- [ ] Set strong PostgreSQL password
- [ ] Configure SSL/TLS for database connections
- [ ] Backup strategy in place
- [ ] Consider read replicas for reporting queries
- [ ] Monitor slow queries (enable query logging)
- [ ] Implement audit logging for sensitive operations
- [ ] Set up alerting for database health

---

## Unresolved Questions

1. **RLS Policy Enforcement:** Current policies allow all authenticated users to see/edit all records. Should implement vendor-scoped access (vendor can only access own data).

2. **Audit Trail:** No audit logging table for tracking data modifications. Consider adding for compliance.

3. **Soft Deletes:** Tables use hard deletes. Consider soft deletes for data recovery and audit trails.

4. **Partition Strategy:** No table partitioning - time_entries may need partitioning by date for high-volume scenarios.

5. **Search Functionality:** No full-text search indexes. Consider adding for task/project searches.

6. **Legacy Field Cleanup:** `tasks.project` string field is legacy but still present. Timeline for removal?

7. **Time Zone Handling:** All timestamps are TIMESTAMP WITH TIME ZONE. Verify frontend properly handles conversions.

8. **Cascade Delete Review:** CASCADE deletes on vendor/project removal could cause data loss. Should soft-delete instead?

9. **Vendor Availability:** No tracking of vendor availability, holidays, or billable hours preferences.

10. **Client Data Structure:** Project structure lacks fields for rates, budgets, or financial tracking beyond hourly rates.

---

