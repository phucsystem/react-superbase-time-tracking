# Time Tracking App

React TypeScript application for tracking development vendor time by task and project, with comprehensive analytics and cost tracking in VND.

**Status**: Active Development | **Last Updated**: 2025-12-20

## Quick Links

- **Project Overview & PDR**: See [docs/project-overview-pdr.md](docs/project-overview-pdr.md)
- **Code Standards**: See [docs/code-standards.md](docs/code-standards.md)
- **Codebase Summary**: See [docs/codebase-summary.md](docs/codebase-summary.md)
- **System Architecture**: See [docs/system-architecture.md](docs/system-architecture.md)

## Key Features

- **Time Tracking**: Log hours in decimal format (0.25-24 hrs/entry) with date control
- **Task Management**: CRUD for tasks with vendor-project associations
- **Analytics Dashboard**: Weekly worklog charts, task breakdown, cost analysis
- **Vendor Management**: Manage vendor profiles, hourly rates, project assignments
- **Role-Based Access**: Admin, Manager, and Vendor roles with appropriate permissions
- **Reports & Export**: Date range filtering, CSV export, cost calculation (VND)

## Quick Start

### Prerequisites

- Docker and Docker Compose
- Make (optional, for convenience commands)

### Development Setup

1. **Clone and setup**:
   ```bash
   git clone <your-repo>
   cd react-superbase-time-tracking
   ```

2. **Start development environment**:
   ```bash
   # Using Make (recommended)
   make setup-dev

   # Or manually
   cp .env.example .env
   docker-compose up --build
   ```

3. **Access the application**:
   - **Frontend**: http://localhost:5173
   - **Supabase Studio**: http://localhost:54323
   - **Supabase API**: http://localhost:54321
   - **PostgreSQL**: localhost:54322

### Production Setup

1. **Create production environment file**:
   ```bash
   cp .env.production.example .env.production
   # Edit .env.production with your actual values
   ```

2. **Start production environment**:
   ```bash
   # Using Make
   make setup-prod

   # Or manually
   docker-compose -f docker-compose.prod.yml --env-file .env.production up --build
   ```

## Commands

### Development

```bash
make setup-dev              # Copy .env.example → .env, then build
make dev                    # Start development environment
make dev-build              # Build and start development
make dev-down               # Stop development environment
make logs                   # Follow development logs
make db-reset               # Reset development database
make db-backup              # Backup PostgreSQL database
make db-restore f=file.sql  # Restore from backup
make dev-db-sync            # Sync local DB from prod (uses PROD_DB_* envs, SSL required)
```

### Production

```bash
make prod             # Start production environment
make prod-build       # Build and start production
make prod-down        # Stop production environment
make logs-prod        # Follow production logs
make db-backup-prod   # Backup production database (Docker-based, no version mismatch)
```

### Frontend-Only (Supabase Cloud)

```bash
make frontend-dev       # Start frontend dev server (Vite hot reload + Supabase Cloud)
make frontend-dev-build # Build and start frontend dev
make frontend-dev-down  # Stop frontend dev
make frontend-logs      # Show frontend dev logs
```

### Utilities

```bash
make init-admin-user  # Create admin user in local Supabase
make clean            # Remove all Docker resources & volumes
make help             # Show all available commands
```

## Development Features

The development environment includes:

- **Hot Reload**: React development server with live updates
- **Full Supabase Stack**: Local database, auth, API, and Studio
- **Sample Data**: Pre-loaded with sample vendors, tasks, and time entries
- **Database Studio**: Visual database management at http://localhost:54323

## Production Features

The production environment provides:

- **Optimized Build**: Multi-stage Docker build for minimal image size
- **Environment Security**: Build-time environment variable injection
- **Health Checks**: Container health monitoring
- **SSL Ready**: Optional nginx proxy configuration
- **Scalable**: Designed for production deployment

## Tech Stack

- **Frontend**: React 18, TypeScript, Tailwind CSS, Vite, Recharts
- **Backend**: Supabase (PostgreSQL + PostgREST + GoTrue Auth)
- **Database**: PostgreSQL 15
- **Infrastructure**: Docker, Docker Compose, Nginx
- **CI/CD**: GitHub Actions

## Database

The application uses 5 core tables:
- **vendors**: Vendor/developer profiles with hourly rates
- **projects**: Project definitions with client association
- **vendor_projects**: Many-to-many vendor-project assignments
- **tasks**: Task definitions linked to vendors & projects
- **time_entries**: Time tracking records with duration

See [docs/system-architecture.md](docs/system-architecture.md) for complete schema details.

## Frontend Scripts

Run from `web-ui/` directory:

```bash
npm run dev        # Start development server (port 5173)
npm run build      # Build for production
npm run preview    # Preview production build
npm run lint       # Run ESLint
npm run typecheck  # Run TypeScript type checking
```

## Environment Setup

### Local Development (Self-Hosted Supabase)

```bash
make setup-dev  # Automated setup
# OR
cp .env.example .env
```

This sets up self-hosted Supabase (7 Docker containers) at http://localhost:5173

### Frontend-Only Testing (Supabase Cloud)

```bash
# Update .env with Supabase Cloud credentials
VITE_SUPABASE_URL=https://your-project.supabase.co
VITE_SUPABASE_ANON_KEY=eyJhbGc...

# Start frontend only
make frontend-dev
```

See [docs/environment-setup-guide.md](docs/environment-setup-guide.md) for detailed guide.

### Production (AWS Amplify)

Reference `.env.example.production` for required variables. Add to AWS Amplify Console:
- `VITE_SUPABASE_URL`: Supabase Cloud URL
- `VITE_SUPABASE_ANON_KEY`: Supabase anon key

## Troubleshooting

| Issue | Solution |
|-------|----------|
| Port conflicts | Modify port mappings in docker-compose.yml |
| Database issues | Run `make db-reset` to reset development DB |
| Build failures | Check `.env` file and `make logs` for errors |
| Services won't start | Ensure Docker daemon is running; check `docker ps` |
| Hot reload not working | Verify volume mount in docker-compose.yml |

Use `make logs` (dev) or `make logs-prod` (production) for detailed debugging.

## Documentation

Complete documentation available in the `docs/` directory:

- **[project-overview-pdr.md](docs/project-overview-pdr.md)** - Project goals, features, roadmap, and requirements
- **[code-standards.md](docs/code-standards.md)** - TypeScript, component patterns, naming conventions, testing
- **[codebase-summary.md](docs/codebase-summary.md)** - Directory structure, architecture overview, file inventory
- **[system-architecture.md](docs/system-architecture.md)** - System design, data flows, infrastructure, security
- **[environment-setup-guide.md](docs/environment-setup-guide.md)** - Environment configuration (local/cloud/production)
- **[testing-with-supabase-cloud.md](docs/testing-with-supabase-cloud.md)** - Frontend testing with Supabase Cloud

## Contributing

See [docs/code-standards.md](docs/code-standards.md) for:
- Code style and naming conventions
- Component architecture patterns
- Testing requirements
- Error handling best practices
- Code review checklist

## Known Issues & Improvements

See [docs/code-standards.md#identified-improvements](docs/code-standards.md#identified-improvements) for:
- Missing test suite (HIGH priority)
- Error boundary implementation (HIGH priority)
- RLS policy enforcement (HIGH priority)
- Code splitting & lazy loading (MEDIUM)
- Real-time sync (MEDIUM)
- Accessibility improvements (MEDIUM)