# React Frontend Codebase Scout Report

**Date**: 2025-12-20  
**Timezone**: Australia/Melbourne  
**Directory**: `/Users/phuc/Code/web/personal-projects/react-superbase-time-tracking/web-ui`

---

## Executive Summary

The Time Tracking App frontend is a modern React 18 + TypeScript application with comprehensive time tracking, vendor management, task administration, and analytics capabilities. The architecture follows component-based patterns with context-based state management for authentication. Supabase integration provides real-time data persistence with role-based access control.

**Key Characteristics**:
- 21 TSX/TS files organized in pages, components, hooks, utils, and types
- Role-based routing (Admin/Manager/Vendor roles)
- Supabase authentication + RLS policies
- Multi-tab dashboard with analytics, reports, and cost calculation
- Form-driven CRUD operations for vendors, projects, tasks
- Time entry logging with date picker and duration tracking

---

## Directory Structure

```
web-ui/
├── src/
│   ├── pages/           # 6 page components (Dashboard, Tasks, LogWork, Vendors, Projects, Login/Register)
│   ├── components/      # 11 reusable components (Forms, Lists, Navbar)
│   ├── hooks/           # 1 custom hook (useAuth with context)
│   ├── utils/           # 1 utility file (Supabase client)
│   ├── types/           # 1 TypeScript interfaces file
│   ├── App.tsx          # Main routing and auth wrapper
│   ├── main.tsx         # React DOM root entry point
│   └── index.css        # Global styles (Tailwind)
├── public/              # Static assets
├── package.json         # Dependencies (React 18, TS, Vite, Tailwind, Supabase)
├── vite.config.ts       # Vite dev server config (port 5173)
├── tsconfig.json        # TypeScript strict mode enabled
├── tailwind.config.js   # Tailwind CSS config
├── postcss.config.js    # PostCSS config
└── Dockerfile.dev/prod  # Docker build configs
```

---

## Component Architecture

### Core Pages (6 files)

| Page | Path | Role Access | Purpose |
|------|------|------------|---------|
| **Dashboard** | `src/pages/Dashboard.tsx` | Admin, Manager | Multi-tab dashboard: Recent time entries, Reports & Analytics (weekly worklog chart, hours breakdown, vendor costs), Cost analysis with VND currency formatting |
| **LogWork** | `src/pages/LogWork.tsx` | All (Vendor, Admin) | Vendor time entry interface: Task selection, time entry list with edit/delete, Log work form modal |
| **Tasks** | `src/pages/Tasks.tsx` | All | Create, edit, delete tasks; role-filtered (vendors see only their tasks) |
| **Vendors** | `src/pages/Vendors.tsx` | Admin, Manager | Manage vendors with project associations; displayed as cards with project listing |
| **Projects** | `src/pages/Projects.tsx` | Admin, Manager | CRUD for projects; status filtering (active/inactive/all); project count summary |
| **Login/Register** | `src/pages/Login.tsx`, `src/pages/Register.tsx` | Public | Email/password auth forms; register defaults role to 'vendor' |

### Core Components (11 files)

| Component | Path | Type | Purpose |
|-----------|------|------|---------|
| **Navbar** | `src/components/Navbar.tsx` | Layout | Navigation with role-aware menu; Settings dropdown for admin; Vendor name greeting |
| **TaskForm** | `src/components/TaskForm.tsx` | Form Modal | Create/edit tasks; vendor-project cascading dropdown; disabled fields for vendor role |
| **TaskList** | `src/components/TaskList.tsx` | List | Table display of tasks with edit/delete actions; shows vendor name, project, creation date |
| **LogWorkForm** | `src/components/LogWorkForm.tsx` | Form Modal | Log work hours: date picker (last 2 days max), decimal hours input, description textarea |
| **LogWorkList** | `src/components/LogWorkList.tsx` | List | Card-based time entry display with duration, date/time, task tags, edit/delete |
| **ProjectForm** | `src/components/ProjectForm.tsx` | Form Modal | Create/edit projects (not fully examined but inferred) |
| **ProjectList** | `src/components/ProjectList.tsx` | List | Display projects with status toggle (not fully examined but inferred) |
| **VendorForm** | `src/components/VendorForm.tsx` | Form Modal | Create/edit vendors with project assignment (not fully examined but inferred) |
| **VendorList** | `src/components/VendorList.tsx` | List | Display vendors with project tags (not fully examined but inferred) |
| **RecentEntries** | `src/components/RecentEntries.tsx` | List | Compact horizontal list of recent time entries; shows task, project, vendor, duration |
| **Timer** | `src/components/Timer.tsx` | Utility | Timer component (exists but not examined; likely for running timers) |

### State Management & Hooks

**AuthProvider Context** (`src/hooks/useAuth.tsx`):
- Global auth state with user object containing `user_metadata.role`
- Methods: `signIn()`, `signUp()`, `signOut()`
- Auto-signup default role: `'vendor'`
- Listener-based session sync with Supabase auth
- Used in `AuthWrapper` component to conditionally show navbar

**Page-Level State**:
- Each page manages local state (useState) for:
  - Lists (tasks, vendors, projects, time entries)
  - Forms (show/hide, editing state)
  - Filters (date range, vendor, project, status)
  - UI (loading, activeTab)

---

## Type Definitions

**File**: `src/types/index.ts`

```typescript
Project {
  id, name, client_name, status ('active'|'inactive'), 
  description?, created_at, updated_at
}

Vendor {
  id, name, email, rate_per_hour?, created_at, updated_at, projects?
}

VendorProject {
  id, vendor_id, project_id, created_at
}

Task {
  id, title, description?, project? (legacy), project_id?, 
  vendor_id, created_at, updated_at, projects?
}

TimeEntry {
  id, task_id, vendor_id, start_time, end_time?, duration?, 
  description?, created_at, updated_at, worked_date?
}

TimeReport {
  task (Task), total_duration (number), entries (TimeEntry[])
}
```

**Key Pattern**: Entities include both string IDs and related objects (vendors, projects) for nested queries.

---

## API & Supabase Integration

**File**: `src/utils/supabase.ts`

```typescript
const supabaseUrl = window.location.origin + '/api'  // Proxied through backend
const supabaseAnonKey = import.meta.env.VITE_SUPABASE_ANON_KEY
const supabase = createClient(supabaseUrl, ' ')  // Empty key (auth via backend proxy)
```

**Integration Pattern**:
- Queries use Supabase JS client with `.select()`, `.insert()`, `.update()`, `.delete()`, `.eq()`, `.lte()`, `.gte()`, `.not()`
- Nested data fetching with `select('*, vendors(*), projects(*)')` syntax
- Order by created_at, filtering by vendor/project IDs
- Time entries grouped by task for reporting

**Common Operations**:
- Fetch tasks/vendors/projects with relationships
- Filter time entries by date range, vendor, task
- Calculate total duration per task for reports
- CSV export of filtered time entries

---

## Routing & Authentication

**File**: `src/App.tsx`

```
PUBLIC:
  /login          → Login page
  /register       → Register page

PROTECTED (all authenticated users):
  /               → DefaultRoute (redirects to /dashboard if admin, /log-work if vendor)
  /tasks          → Tasks page
  /log-work       → LogWork page

PROTECTED (Admin/Manager only):
  /dashboard      → Dashboard with reports & analytics
  /vendors        → Vendor management
  /projects       → Project management
```

**Role-Based Access**:
- `ProtectedRoute` wrapper checks `user.user_metadata.role`
- Admin/Manager → Dashboard, Vendors, Projects
- Vendor → Redirected to /log-work if accessing restricted routes
- Vendors see filtered data (only their tasks, entries)

---

## Key Features & Patterns

### 1. Time Tracking
- Log hours in decimal format (0.25 to 24 hours per entry)
- Date picker: current date or up to 2 days in past
- Duration stored in seconds; displayed as "Xh Ym"
- Worked date field for backdated entries

### 2. Dashboard Analytics
- **Tab 1 - Recent Entries**: Last 10 time entries with task, vendor, project, duration
- **Tab 2 - Reports & Analytics**:
  - Date range selector (This Week, This Month, Last Month, 2 Months Ago, Custom)
  - Filter by project and vendor
  - Weekly worklog chart (BarChart from Recharts) with 10-hour reference line
  - Total hours, task count, entry count cards
  - Time-by-task table with hours, entry count
  - CSV export functionality
- **Tab 3 - Costs**:
  - VND currency formatting
  - Vendor → rate_per_hour * hours calculation
  - Total cost across filtered vendors
  - Detailed cost breakdown table

### 3. Form Patterns
- Modal overlays with `fixed inset-0 bg-black bg-opacity-50`
- Form submission → Update/Insert to Supabase → Refresh list → Close modal
- Cascading dropdowns (Vendor → Projects for that vendor)
- Vendor users have disabled vendor field (locked to their own)

### 4. Data Relationships
- Vendors have many Tasks
- Vendors have many Projects (through vendor_projects table)
- Projects have many Tasks
- Tasks have many TimeEntries
- Nested queries fetch related objects automatically

### 5. Filtering & Search
- Vendor-aware: Vendors only see their own tasks/entries
- Date range filtering with date-fns helpers
- Project/vendor dropdown filters on dashboard
- Status filters for projects (active/inactive)

---

## UI/UX Patterns

### Design System
- **Colors**: Blue (#0ea5e9, #2563eb) primary, red/green for actions, gray for UI
- **Components**: Lucide React icons throughout (Clock, Users, Download, Trash2, etc.)
- **Layout**: Tailwind CSS utility classes (flex, grid, space-*, px-, py-)
- **Forms**: Standard text inputs, selects, textareas with focus:ring-blue-500 pattern
- **Tables**: Hover effects (hover:bg-gray-50), striped rows, fixed column widths

### Interactive Elements
- Tabs for dashboard sections (border-b-2 border-blue-600 for active)
- Modal dialogs with X close button
- Hover state buttons (hover:bg-blue-700, hover:text-gray-900)
- Disabled states for loading (opacity-50, cursor-not-allowed)
- Toast-like alerts for errors (bg-red-50 border border-red-200)

### Responsive Design
- Mobile-first approach with Tailwind
- Grid layouts: `grid-cols-1 md:grid-cols-3` for responsive cards
- Overflow-x-auto for tables
- Flexbox for alignment and spacing

---

## Dependencies & Tech Stack

**Key Packages** (from package.json):
- `react` (18.3.1) + `react-dom` (18.3.1): UI framework
- `typescript` (5.8.3): Type safety
- `vite` (5.0.8): Build tool, dev server
- `tailwindcss` (3.4.0): Utility CSS
- `react-router-dom` (6.30.1): Client-side routing
- `@supabase/supabase-js` (2.39.0): Backend integration
- `lucide-react` (0.312.0): Icon library
- `recharts` (2.15.3): Chart library (BarChart, Tooltip, Legend)
- `date-fns` (3.6.0): Date formatting & manipulation
- `dayjs` (1.11.12): Alternative date library (used in LogWorkForm)
- `@mui/material` (7.1.0) + `@mui/x-date-pickers` (8.5.0): Material Design date pickers
- `@emotion/react` + `@emotion/styled`: CSS-in-JS (MUI dependency)

**Dev Dependencies**:
- TypeScript eslint, eslint plugin react-hooks, vite react plugin
- PostCSS with Autoprefixer

---

## Build & Development Configuration

**Vite Config** (`vite.config.ts`):
```typescript
export default defineConfig({
  plugins: [react()],
  server: {
    host: true,        // Listen on all interfaces
    port: 5173,        // Dev server port
  },
})
```

**TypeScript Config** (`tsconfig.json`):
- Target ES2020
- Strict mode enabled
- JSX as react-jsx
- No unused locals/params warnings treated as errors

**Scripts** (npm run):
- `dev`: Start Vite dev server
- `build`: Production build
- `preview`: Preview production build
- `lint`: ESLint check
- `typecheck`: TypeScript type checking

---

## Code Organization Insights

### Naming Conventions
- Components: PascalCase (TaskForm, LogWorkList)
- Files: Match component name (TaskForm.tsx)
- Variables: camelCase (selectedVendorId, showForm)
- Constants/Types: PascalCase (Project, TimeEntry, AuthContextType)
- Handlers: camelCase verb prefix (handleSubmit, handleDelete, handleEditTask)

### Import Patterns
- Relative imports for local modules (`../pages/Dashboard`)
- Barrel exports possible but not heavily used
- React hooks imported from 'react'
- Icons imported individually from lucide-react

### Error Handling
- Try-catch blocks in async operations
- Console.error logging for debugging
- User-facing error messages in forms (setError state)
- Confirmation dialogs for destructive actions

### Performance Patterns
- useEffect dependency arrays properly defined
- No infinite loops detected
- Lazy loading not heavily used (could be optimized)
- List rendering with proper keys (entry.id, task.id)

---

## Data Flow Examples

### Creating a Task
1. User clicks "Add Task" → `setShowForm(true)`
2. `TaskForm` modal opens, fetches vendors & projects
3. User selects vendor → `fetchProjectsForVendor()` cascades projects
4. Form submit → `supabase.from('tasks').insert([submitData])`
5. Success → `onSave()` closes modal & refreshes list
6. TaskList re-renders with new task

### Logging Work Hours
1. User selects vendor → filters tasks for that vendor
2. Clicks "Log Work" on task → `LogWorkForm` modal opens
3. Sets date (picker), hours, description
4. Submit → Calculates start_time (now - duration), end_time (now), duration_seconds
5. Insert/Update in time_entries
6. Closes modal, refreshes LogWorkList component

### Dashboard Analytics
1. Page loads → Fetch tasks, recent entries, vendors, projects
2. User selects date range (week/month/custom)
3. Filters time_entries by start_time within range
4. Groups by task, sums duration
5. Renders BarChart with weekly data, Tables with task breakdown
6. Can filter by project/vendor → Recalculates totals, CSV export

---

## Notable Patterns & Best Practices

1. **Separation of Concerns**: Pages handle data fetching, components handle rendering
2. **Controlled Components**: Forms use state for inputs with onChange handlers
3. **Context for Global State**: Auth state isolated in custom hook
4. **Role-Based Rendering**: Conditional navigation & field disabling based on user role
5. **Responsive Tables**: Horizontal scroll on mobile, proper column widths
6. **Date Utilities**: Consistent use of date-fns for formatting
7. **Currency Formatting**: Intl.NumberFormat for VND currency in costs tab
8. **Loading States**: Loading spinners, disabled buttons during async operations
9. **Nested Data Queries**: Leverages Supabase nested select for reduced queries
10. **Cascading Dropdowns**: Vendor selection triggers project fetch

---

## Potential Improvements & Observations

1. **Supabase Key Issue**: Empty string in createClient (security concern if exposed)
2. **Timer Component**: Exists but unused in examined components; unclear if functional
3. **Type Safety**: Some `any` types used in data transformations (could be stricter)
4. **Error Boundaries**: No React error boundaries implemented
5. **State Management**: Could benefit from useReducer for complex pages like Dashboard
6. **Code Splitting**: No dynamic imports; all components bundled together
7. **Testing**: No test files found (jest/vitest setup absent)
8. **Accessibility**: Limited ARIA labels, form labels present but could be expanded
9. **Duplicate Logic**: formatDuration() duplicated across components (could be utility)
10. **Real-Time Updates**: No subscription listeners; requires manual refetch

---

## File Inventory

```
Critical Files (8):
  src/App.tsx                                # Main router & auth wrapper
  src/hooks/useAuth.tsx                      # Auth context provider
  src/utils/supabase.ts                      # Supabase client
  src/types/index.ts                         # TypeScript interfaces
  src/pages/Dashboard.tsx                    # Analytics & reports hub (544 lines)
  src/pages/LogWork.tsx                      # Vendor time logging (288 lines)
  src/components/LogWorkForm.tsx             # Time entry form modal
  src/components/Navbar.tsx                  # Navigation header

Core Pages (6):
  src/pages/Dashboard.tsx, LogWork.tsx, Tasks.tsx, Vendors.tsx, 
  Projects.tsx, Login.tsx, Register.tsx

Components (11):
  TaskForm.tsx, TaskList.tsx, LogWorkForm.tsx, LogWorkList.tsx,
  ProjectForm.tsx, ProjectList.tsx, VendorForm.tsx, VendorList.tsx,
  RecentEntries.tsx, Navbar.tsx, Timer.tsx

Config (5):
  vite.config.ts, tsconfig.json, tailwind.config.js, 
  postcss.config.js, package.json
```

---

## Summary Statistics

- **Total Components**: 11 (pages: 6, components: 5 major + Navbar + Timer)
- **Total Lines of Code**: ~2,500 (estimates based on examined files)
- **TypeScript Files**: 23 (21 TSX + 2 TS)
- **Dependencies**: 16 direct, ~50+ transitive
- **Pages/Routes**: 7 public+protected pages
- **Data Models**: 6 TypeScript interfaces
- **Database Tables Referenced**: vendors, tasks, projects, time_entries, vendor_projects
- **Key Integrations**: Supabase Auth, Supabase DB, Recharts, MUI DatePickers, Lucide Icons

---

## Unresolved Questions

1. **Timer Component**: Is `Timer.tsx` actively used? Current implementation unclear.
2. **Supabase Proxy**: How is the empty anon key handled by backend proxy?
3. **Project Assignment**: How are vendors assigned to projects in VendorForm?
4. **Real-Time Sync**: Are there Supabase subscriptions for real-time updates?
5. **PDF/Report Export**: CSV export exists; are PDF reports planned?
6. **Offline Support**: Is there service worker or offline caching?
7. **Form Validation**: Are there additional validators beyond HTML5?

---

**Report Generated**: 2025-12-20  
**Scout**: React Frontend Architecture Analysis
