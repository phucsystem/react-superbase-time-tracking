# Code Standards & Best Practices

**Last Updated**: 2025-12-20
**TypeScript Version**: 5.8.3 (strict mode enabled)
**Frontend Framework**: React 18.3.1 with TypeScript
**Build Tool**: Vite 5.0.8

---

## Table of Contents

1. [TypeScript Standards](#typescript-standards)
2. [Component Architecture](#component-architecture)
3. [Naming Conventions](#naming-conventions)
4. [File Organization](#file-organization)
5. [State Management](#state-management)
6. [Error Handling](#error-handling)
7. [Testing Requirements](#testing-requirements)
8. [Performance Patterns](#performance-patterns)
9. [Security Practices](#security-practices)
10. [Identified Improvements](#identified-improvements)

---

## TypeScript Standards

### Strict Mode Enabled

```typescript
// tsconfig.json
{
  "compilerOptions": {
    "strict": true,
    "noImplicitAny": true,
    "strictNullChecks": true,
    "strictFunctionTypes": true,
    "noUnusedLocals": true,
    "noUnusedParameters": true,
    "noImplicitReturns": true,
    "noFallthroughCasesInSwitch": true,
    "target": "ES2020",
    "jsx": "react-jsx"
  }
}
```

### Type Definitions

**File Location**: `src/types/index.ts`

**Required Types**:

```typescript
// Domain models
interface Project {
  id: string;
  name: string;
  client_name: string;
  status: 'active' | 'inactive';
  description?: string;
  created_at: string;
  updated_at: string;
}

interface Vendor {
  id: string;
  name: string;
  email: string;
  rate_per_hour?: number;
  created_at: string;
  updated_at: string;
  projects?: Project[];
}

interface Task {
  id: string;
  title: string;
  description?: string;
  project?: string; // legacy field, use project_id
  project_id?: string;
  vendor_id: string;
  created_at: string;
  updated_at: string;
  projects?: Project;
  vendors?: Vendor;
}

interface TimeEntry {
  id: string;
  task_id: string;
  vendor_id: string;
  start_time: string;
  end_time?: string;
  duration?: number; // seconds
  worked_date?: string;
  description?: string;
  created_at: string;
  updated_at: string;
  task?: Task;
  vendor?: Vendor;
}

interface TimeReport {
  task: Task;
  total_duration: number;
  entries: TimeEntry[];
}

// Authentication
interface AuthUser {
  id: string;
  email: string;
  user_metadata: {
    role: 'admin' | 'manager' | 'vendor';
  };
}

interface AuthContextType {
  user: AuthUser | null;
  loading: boolean;
  signIn: (email: string, password: string) => Promise<void>;
  signUp: (email: string, password: string) => Promise<void>;
  signOut: () => Promise<void>;
}
```

### Type Import/Export Pattern

```typescript
// Use type imports for types only
import type { AuthUser, Task } from '../types';

// Use normal imports for runtime code
import { supabase } from '../utils/supabase';
```

### Avoid `any` Type

**WRONG**:
```typescript
const data: any = response.data;
```

**RIGHT**:
```typescript
const data: Task[] = response.data;
```

### Function Return Types

All functions must have explicit return types:

```typescript
// WRONG
const fetchTasks = async (vendorId: string) => {
  // ...
};

// RIGHT
const fetchTasks = async (vendorId: string): Promise<Task[]> => {
  // ...
};
```

---

## Component Architecture

### Component Types

**Page Components** (in `src/pages/`):
- Full page with layout and navigation
- Handle data fetching for the page
- Manage page-level state
- Example: `Dashboard.tsx`, `LogWork.tsx`

**UI Components** (in `src/components/`):
- Reusable, focused, single-responsibility
- Accept data via props
- Emit events via callbacks
- Examples: `TaskForm.tsx`, `TaskList.tsx`

**Hooks** (in `src/hooks/`):
- Encapsulate stateful logic
- Reusable across components
- Example: `useAuth.tsx`

### Component Structure

```typescript
import React, { useState, useEffect } from 'react';
import type { Task } from '../types';
import { supabase } from '../utils/supabase';

interface TaskListProps {
  vendorId: string;
  onTaskSelect: (task: Task) => void;
}

export const TaskList: React.FC<TaskListProps> = ({ vendorId, onTaskSelect }) => {
  const [tasks, setTasks] = useState<Task[]>([]);
  const [loading, setLoading] = useState(true);
  const [error, setError] = useState<string | null>(null);

  useEffect(() => {
    fetchTasks();
  }, [vendorId]);

  const fetchTasks = async () => {
    try {
      setLoading(true);
      const { data, error: err } = await supabase
        .from('tasks')
        .select('*')
        .eq('vendor_id', vendorId);

      if (err) throw err;
      setTasks(data || []);
    } catch (err) {
      setError(err instanceof Error ? err.message : 'Unknown error');
    } finally {
      setLoading(false);
    }
  };

  if (loading) return <div>Loading...</div>;
  if (error) return <div className="text-red-600">Error: {error}</div>;

  return (
    <div>
      {tasks.map((task) => (
        <button
          key={task.id}
          onClick={() => onTaskSelect(task)}
          className="p-2 hover:bg-gray-100"
        >
          {task.title}
        </button>
      ))}
    </div>
  );
};
```

### Props Interface

```typescript
interface ComponentProps {
  // Data props first
  data: string;
  items?: Item[];

  // Callback props second
  onSave?: (data: unknown) => void;
  onDelete?: (id: string) => void;

  // Style props last
  className?: string;
  variant?: 'primary' | 'secondary';
}
```

### Controlled Components

All form inputs must be controlled:

```typescript
// WRONG - uncontrolled input
const TaskForm = () => {
  const inputRef = useRef<HTMLInputElement>(null);
  return <input ref={inputRef} type="text" />;
};

// RIGHT - controlled input
const TaskForm = () => {
  const [title, setTitle] = useState('');
  return (
    <input
      type="text"
      value={title}
      onChange={(e) => setTitle(e.target.value)}
    />
  );
};
```

---

## Naming Conventions

### Variables & Functions

```typescript
// camelCase for variables and functions
const userEmail = 'user@example.com';
const fetchUserData = async () => {};
const handleTaskSubmit = () => {};
```

### Components & Types

```typescript
// PascalCase for components and interfaces
interface TaskFormProps {}
const TaskForm: React.FC<TaskFormProps> = () => {};

// Files match component name
// TaskForm.tsx (not task-form.tsx or taskForm.tsx)
```

### Constants

```typescript
// UPPER_SNAKE_CASE for constants
const API_BASE_URL = 'http://localhost:54321';
const MAX_TIME_ENTRY_HOURS = 24;
const VENDOR_ROLES = ['admin', 'manager', 'vendor'] as const;
```

### Event Handlers

```typescript
// Prefix with 'handle' for event handlers
const handleTaskSubmit = (task: Task) => {};
const handleDeleteClick = () => {};
const handleInputChange = (e: React.ChangeEvent<HTMLInputElement>) => {};

// Prefix with 'on' for callback props
interface ButtonProps {
  onClick?: () => void;
  onSubmit?: (data: unknown) => void;
}
```

### Private Functions

```typescript
// Prefix with underscore for private-ish functions (convention, not enforced)
const _formatDuration = (seconds: number): string => {
  const hours = Math.floor(seconds / 3600);
  const minutes = Math.floor((seconds % 3600) / 60);
  return `${hours}h ${minutes}m`;
};
```

### Boolean Variables

```typescript
// Prefix with 'is', 'has', 'should' for booleans
const isLoading = false;
const hasError = true;
const shouldShowForm = true;
```

---

## File Organization

### Directory Structure

```
src/
├── pages/                  # Page components
│   ├── Dashboard.tsx
│   ├── LogWork.tsx
│   ├── Tasks.tsx
│   ├── Vendors.tsx
│   ├── Projects.tsx
│   ├── Login.tsx
│   └── Register.tsx
│
├── components/             # Reusable UI components
│   ├── Navbar.tsx
│   ├── TaskForm.tsx
│   ├── TaskList.tsx
│   ├── LogWorkForm.tsx
│   ├── LogWorkList.tsx
│   ├── ProjectForm.tsx
│   ├── ProjectList.tsx
│   ├── VendorForm.tsx
│   ├── VendorList.tsx
│   ├── RecentEntries.tsx
│   └── Timer.tsx
│
├── hooks/                  # Custom React hooks
│   └── useAuth.tsx
│
├── utils/                  # Utility functions
│   └── supabase.ts
│
├── types/                  # TypeScript interfaces
│   └── index.ts
│
├── App.tsx                 # Main router
├── main.tsx                # Entry point
└── index.css               # Global styles
```

### Import Order

```typescript
// 1. React imports
import React, { useState, useEffect } from 'react';

// 2. Third-party libraries
import { createClient } from '@supabase/supabase-js';
import { formatDate } from 'date-fns';

// 3. Internal imports (absolute or relative)
import type { Task } from '../types';
import { supabase } from '../utils/supabase';

// 4. Styles
import styles from './TaskForm.module.css'; // if using CSS modules
```

### File Naming

```
// Components (PascalCase)
TaskForm.tsx
TaskList.tsx
Navbar.tsx

// Utilities (camelCase)
supabase.ts
formatters.ts

// Pages (PascalCase)
Dashboard.tsx
Login.tsx

// Types (camelCase or index.ts)
types/index.ts
```

---

## State Management

### Page-Level State

Use `useState` for page-specific state:

```typescript
const Dashboard: React.FC = () => {
  const [activeTab, setActiveTab] = useState<'entries' | 'reports' | 'costs'>('entries');
  const [dateRange, setDateRange] = useState<[string, string]>([
    format(startOfWeek(new Date()), 'yyyy-MM-dd'),
    format(endOfWeek(new Date()), 'yyyy-MM-dd'),
  ]);
  const [filteredEntries, setFilteredEntries] = useState<TimeEntry[]>([]);

  // ... rest of component
};
```

### Context for Global State

Use Context for global state (authentication only currently):

```typescript
// hooks/useAuth.tsx
interface AuthContextType {
  user: AuthUser | null;
  loading: boolean;
  signIn: (email: string, password: string) => Promise<void>;
  signUp: (email: string, password: string) => Promise<void>;
  signOut: () => Promise<void>;
}

const AuthContext = React.createContext<AuthContextType | undefined>(undefined);

export const AuthProvider: React.FC<{ children: React.ReactNode }> = ({ children }) => {
  const [user, setUser] = useState<AuthUser | null>(null);
  const [loading, setLoading] = useState(true);

  useEffect(() => {
    // Subscribe to auth changes
    const { data: { subscription } } = supabase.auth.onAuthStateChange(async (event, session) => {
      setUser(session?.user as AuthUser || null);
      setLoading(false);
    });

    return () => subscription?.unsubscribe();
  }, []);

  const signIn = async (email: string, password: string) => {
    const { error } = await supabase.auth.signInWithPassword({ email, password });
    if (error) throw error;
  };

  const value: AuthContextType = { user, loading, signIn, signUp, signOut };
  return <AuthContext.Provider value={value}>{children}</AuthContext.Provider>;
};

export const useAuth = (): AuthContextType => {
  const context = React.useContext(AuthContext);
  if (!context) throw new Error('useAuth must be used within AuthProvider');
  return context;
};
```

### Avoid Prop Drilling

```typescript
// WRONG - passing props through many levels
const Page = () => <ComponentA user={user} />;
const ComponentA = ({ user }) => <ComponentB user={user} />;
const ComponentB = ({ user }) => <ComponentC user={user} />;
const ComponentC = ({ user }) => <div>{user.name}</div>;

// RIGHT - use context
const Page = () => <ComponentC />;
const ComponentC = () => {
  const { user } = useAuth();
  return <div>{user.name}</div>;
};
```

---

## Error Handling

### Async/Await Pattern

```typescript
const fetchTasks = async (vendorId: string): Promise<Task[]> => {
  try {
    const { data, error } = await supabase
      .from('tasks')
      .select('*')
      .eq('vendor_id', vendorId);

    if (error) throw error;
    return data || [];
  } catch (err) {
    console.error('Failed to fetch tasks:', err);
    throw err; // Re-throw for caller to handle
  }
};
```

### Error Messages

```typescript
// Provide context for debugging
const handleTaskSubmit = async (task: Task) => {
  try {
    const { error } = await supabase.from('tasks').insert([task]);
    if (error) throw new Error(`Failed to create task: ${error.message}`);
    setSuccess('Task created successfully');
  } catch (err) {
    const message = err instanceof Error ? err.message : 'Unknown error';
    setError(message);
    console.error('Task submission error:', { task, error: message });
  }
};
```

### Null/Undefined Checks

```typescript
// Use optional chaining and nullish coalescing
const authorName = author?.name ?? 'Unknown Author';
const projectCount = vendor?.projects?.length ?? 0;

// Type guards for type narrowing
if (response && 'data' in response && response.data) {
  console.log(response.data.length);
}
```

### Missing: Error Boundaries

Error boundaries not currently implemented. Consider adding:

```typescript
interface ErrorBoundaryProps {
  children: React.ReactNode;
  fallback?: React.ReactNode;
}

interface ErrorBoundaryState {
  hasError: boolean;
  error: Error | null;
}

export class ErrorBoundary extends React.Component<ErrorBoundaryProps, ErrorBoundaryState> {
  constructor(props: ErrorBoundaryProps) {
    super(props);
    this.state = { hasError: false, error: null };
  }

  static getDerivedStateFromError(error: Error): ErrorBoundaryState {
    return { hasError: true, error };
  }

  componentDidCatch(error: Error, errorInfo: React.ErrorInfo) {
    console.error('Error boundary caught:', error, errorInfo);
  }

  render() {
    if (this.state.hasError) {
      return this.props.fallback || <div>Something went wrong</div>;
    }
    return this.props.children;
  }
}
```

---

## Testing Requirements

### Current Status: NO TESTS IMPLEMENTED

**Issue**: No test files, no test setup (jest/vitest not configured)

### Required Test Structure

**Setup**: Use Vitest (Vite-native test runner)

```typescript
// vitest.config.ts
import { defineConfig } from 'vitest/config';
import react from '@vitejs/plugin-react';

export default defineConfig({
  plugins: [react()],
  test: {
    globals: true,
    environment: 'jsdom',
    setupFiles: ['./src/test/setup.ts'],
  },
});
```

### Test File Naming

```
src/
├── components/
│   ├── TaskList.tsx
│   └── TaskList.test.tsx        # 1:1 with component
├── pages/
│   ├── Dashboard.tsx
│   └── Dashboard.test.tsx
└── hooks/
    ├── useAuth.tsx
    └── useAuth.test.ts
```

### Component Test Example

```typescript
// TaskList.test.tsx
import { describe, it, expect, vi } from 'vitest';
import { render, screen, fireEvent } from '@testing-library/react';
import { TaskList } from './TaskList';
import type { Task } from '../types';

describe('TaskList', () => {
  const mockTasks: Task[] = [
    {
      id: '1',
      title: 'Task 1',
      vendor_id: 'vendor-1',
      created_at: new Date().toISOString(),
      updated_at: new Date().toISOString(),
    },
  ];

  it('renders tasks', () => {
    render(<TaskList tasks={mockTasks} onSelect={() => {}} />);
    expect(screen.getByText('Task 1')).toBeInTheDocument();
  });

  it('calls onSelect when task clicked', () => {
    const onSelect = vi.fn();
    render(<TaskList tasks={mockTasks} onSelect={onSelect} />);
    fireEvent.click(screen.getByText('Task 1'));
    expect(onSelect).toHaveBeenCalledWith(mockTasks[0]);
  });

  it('renders empty state when no tasks', () => {
    render(<TaskList tasks={[]} onSelect={() => {}} />);
    expect(screen.getByText(/no tasks/i)).toBeInTheDocument();
  });
});
```

### Coverage Target: 80%+

```typescript
// vitest.config.ts (add to existing config)
test: {
  coverage: {
    provider: 'v8',
    reporter: ['text', 'json', 'html'],
    exclude: [
      'node_modules/',
      'src/test/',
      '**/*.d.ts',
      '**/*.test.ts',
      'src/main.tsx',
    ],
    lines: 80,
    functions: 80,
    branches: 80,
    statements: 80,
  },
}
```

---

## Performance Patterns

### Code Splitting (Currently Not Implemented)

```typescript
// Use React.lazy for page components
import { lazy, Suspense } from 'react';

const Dashboard = lazy(() => import('../pages/Dashboard'));
const LogWork = lazy(() => import('../pages/LogWork'));

// In router
<Route
  path="/dashboard"
  element={
    <Suspense fallback={<div>Loading...</div>}>
      <Dashboard />
    </Suspense>
  }
/>
```

### Memoization

```typescript
// Memoize expensive computations
const TaskList = React.memo(({ tasks }: TaskListProps) => {
  return tasks.map((task) => <TaskItem key={task.id} task={task} />);
});

// Memoize callbacks in parent
const handleTaskSelect = useCallback((task: Task) => {
  setSelectedTask(task);
}, []);
```

### useEffect Dependencies

```typescript
// WRONG - missing dependency
useEffect(() => {
  fetchTasks(vendorId);
}, []); // vendorId missing!

// RIGHT - all dependencies included
useEffect(() => {
  fetchTasks(vendorId);
}, [vendorId]);
```

### List Rendering

Always use stable keys:

```typescript
// WRONG - using index as key
{tasks.map((task, index) => (
  <TaskItem key={index} task={task} /> // BAD: order changes break identity
))}

// RIGHT - use unique identifier
{tasks.map((task) => (
  <TaskItem key={task.id} task={task} />
))}
```

---

## Security Practices

### Supabase Integration

```typescript
// utils/supabase.ts
import { createClient } from '@supabase/supabase-js';

const supabaseUrl = window.location.origin + '/api'; // Proxied through backend
const supabaseAnonKey = import.meta.env.VITE_SUPABASE_ANON_KEY;

export const supabase = createClient(supabaseUrl, supabaseAnonKey);
```

### Environment Variables

- **Frontend (public)**: `VITE_SUPABASE_URL`, `VITE_SUPABASE_ANON_KEY`
- **Backend (secret)**: `JWT_SECRET`, `POSTGRES_PASSWORD`, `SUPABASE_SERVICE_ROLE_KEY`

Never expose secrets in frontend code.

### Authentication

```typescript
// Always check authentication state
const ProtectedRoute = ({ children }: { children: React.ReactNode }) => {
  const { user, loading } = useAuth();

  if (loading) return <div>Loading...</div>;
  if (!user) return <Navigate to="/login" />;

  return <>{children}</>;
};
```

### Role-Based Access

```typescript
// Check roles before rendering sensitive UI
const isAdmin = user?.user_metadata?.role === 'admin';
const isManagerOrAdmin = ['admin', 'manager'].includes(user?.user_metadata?.role);

return (
  <>
    {isAdmin && <AdminPanel />}
    {isManagerOrAdmin && <ReportsTab />}
  </>
);
```

---

## Identified Improvements

### High Priority

1. **Add Test Suite**
   - Setup Vitest with jsdom
   - Target 80%+ coverage
   - Include component, hook, utility tests
   - Estimated effort: 40 hours

2. **Implement Error Boundaries**
   - Add React.ErrorBoundary wrapper
   - Fallback UI for crashes
   - Error logging to monitoring service
   - Estimated effort: 8 hours

3. **Fix Supabase Key Issue**
   - Empty string in createClient is security concern
   - Document proxy behavior
   - Verify backend proxy setup
   - Estimated effort: 4 hours

4. **Enforce RLS in Production**
   - Implement vendor-scoped access policies
   - Managers access assigned vendors only
   - Admins access all
   - Estimated effort: 12 hours

### Medium Priority

5. **Code Splitting & Lazy Loading**
   - Use React.lazy for routes
   - Implement Suspense boundaries
   - Reduces initial bundle size
   - Estimated effort: 6 hours

6. **Type Safety Improvements**
   - Remove remaining `any` types
   - Stricter type definitions
   - Better error type handling
   - Estimated effort: 8 hours

7. **Duplicate Function Consolidation**
   - Extract `formatDuration()` to utils
   - Create shared date formatters
   - Centralize currency formatting
   - Estimated effort: 4 hours

8. **Real-Time Updates**
   - Implement Supabase subscriptions
   - Auto-refresh on remote changes
   - WebSocket connections
   - Estimated effort: 16 hours

### Low Priority

9. **Accessibility Improvements**
   - Add ARIA labels throughout
   - Improve keyboard navigation
   - WCAG AA compliance
   - Estimated effort: 12 hours

10. **Performance Optimization**
    - Profile bundle size
    - Optimize chart rendering
    - Implement virtual scrolling for long lists
    - Estimated effort: 8 hours

11. **Offline Support**
    - Service worker for offline caching
    - Local storage for pending entries
    - Sync when back online
    - Estimated effort: 20 hours

12. **Dark Mode**
    - Tailwind dark: variant configuration
    - System preference detection
    - User preference persistence
    - Estimated effort: 6 hours

---

## Code Review Checklist

Before submitting PR, verify:

- [ ] TypeScript compiles without warnings
- [ ] No `any` types (except justified cases)
- [ ] All functions have explicit return types
- [ ] Props interface defined for components
- [ ] Error handling with try-catch where appropriate
- [ ] No hardcoded values (use constants or env vars)
- [ ] Naming conventions followed
- [ ] File organization follows structure
- [ ] No console.log statements (except dev)
- [ ] Unit tests added (if feature not existing)
- [ ] ESLint passes (`npm run lint`)
- [ ] No security concerns (env vars, auth checks)
- [ ] Commented for non-obvious logic
- [ ] No unused imports or variables
- [ ] PR description explains "why" not just "what"
