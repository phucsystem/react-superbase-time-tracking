# Documentation Index

Complete documentation for React Supabase Time Tracking application. Last updated: 2025-12-20

---

## Quick Navigation

### For Different Audiences

**Developers** → Start here:
1. Read [code-standards.md](code-standards.md) (naming, patterns, testing)
2. Reference [codebase-summary.md](codebase-summary.md) (where things are)
3. Study [system-architecture.md](system-architecture.md) (how it works)

**Project Managers/Stakeholders** → Start here:
1. Read [project-overview-pdr.md](project-overview-pdr.md) (what/why/when)
2. Check roadmap & success metrics
3. Review known issues & improvements

**Architects** → Start here:
1. Study [system-architecture.md](system-architecture.md) (design, scaling, security)
2. Review infrastructure & deployment
3. Check unresolved architectural questions

**DevOps/Infrastructure** → Start here:
1. Read deployment section in [system-architecture.md](system-architecture.md)
2. Check environment variables in [codebase-summary.md](codebase-summary.md)
3. Review monitoring recommendations

---

## Documentation Files

### 1. project-overview-pdr.md

**Purpose**: Project definition, goals, features, roadmap, requirements
**Audience**: All stakeholders, PMs, developers
**Size**: 440 lines, 16KB
**Key Sections**:
- Executive summary
- Target users & use cases
- Functional & non-functional requirements
- User stories with acceptance criteria
- Project roadmap (Phase 1-4)
- Current status & known issues
- Success metrics
- 10 unresolved questions

**Read when**: Planning features, onboarding new team members, defining requirements

---

### 2. code-standards.md

**Purpose**: Code organization, patterns, naming conventions, testing, best practices
**Audience**: Developers, code reviewers
**Size**: 938 lines, 21KB
**Key Sections**:
- TypeScript strict mode standards
- Component architecture (pages vs components vs hooks)
- Naming conventions (camelCase, PascalCase, UPPER_SNAKE_CASE)
- File organization & import order
- State management (useState, Context, avoid prop drilling)
- Error handling patterns
- Testing requirements (Vitest setup) - CURRENTLY MISSING
- Performance patterns (code splitting, memoization)
- Security practices (auth, env vars, role checks)
- 12 improvements with effort estimates
- Code review checklist

**Read when**: Before writing code, during code review, implementing new features

---

### 3. codebase-summary.md

**Purpose**: Codebase overview, directory structure, architecture, file inventory
**Audience**: Developers, architects, onboarding
**Size**: 460 lines, 15KB
**Key Sections**:
- Complete directory structure (66 files)
- Frontend architecture (tech stack, pages, components)
- Type definitions catalog
- Routing & authentication
- Key features breakdown
- Backend Supabase stack
- Database schema (5 tables, 1 view, indexes)
- Infrastructure & deployment
- Code metrics & statistics
- 10 unresolved questions

**Read when**: Onboarding, understanding system structure, planning refactors

---

### 4. system-architecture.md

**Purpose**: System design, component interactions, data flows, infrastructure, security
**Audience**: Architects, senior developers, DevOps engineers
**Size**: 734 lines, 25KB
**Key Sections**:
- High-level architecture diagram
- System components (Frontend, PostgREST, GoTrue, PostgreSQL, Nginx)
- Data flow patterns (3 major flows with diagrams)
- Authentication & authorization (JWT, RBAC, RLS)
- Infrastructure (Docker, services, dev vs prod)
- Database integrity & constraints
- Performance optimization (indexes, query patterns)
- Scalability considerations
- Security architecture
- Disaster recovery & backup
- Monitoring & observability
- 10 unresolved architectural questions

**Read when**: Planning deployments, understanding data flows, security reviews, scaling

---

## Key Metrics

| Metric | Value |
|--------|-------|
| Total Documentation | 2,572 lines, 77KB |
| Files | 4 comprehensive docs + README |
| Diagrams/Tables | 25+ |
| Code Examples | 40+ |
| Cross-references | 100+ |
| Unresolved Questions | 30 total |
| Identified Improvements | 12 with effort estimates |
| Code Coverage (Tests) | 0% (documented gap) |

---

## Important Sections

### Code Standards to Follow

- TypeScript strict mode enabled
- All functions must have explicit return types
- No `any` types (with documented exceptions)
- Component props must have interface
- Naming: camelCase (variables), PascalCase (components), UPPER_SNAKE_CASE (constants)
- File organization: pages/, components/, hooks/, utils/, types/

See [code-standards.md](code-standards.md#typescript-standards)

### Database Structure

- 5 core tables: vendors, projects, vendor_projects, tasks, time_entries
- 1 view: vendor_auth_users (auth integration)
- 9 indexes for performance
- Automatic `updated_at` triggers on all tables

See [system-architecture.md#database-postgresq-15](system-architecture.md#4-database-postgresql-15)

### Deployment Ports

**Development**:
- Frontend (Vite): 5173
- Nginx Proxy: 3002 → 3000 (internal)
- PostgreSQL: 54322
- PostgREST API: 54320
- Auth (GoTrue): 54321
- Studio: 54323

**Production**:
- Nginx HTTP: 3002 → 80
- Nginx HTTPS: 443 → 443
- Frontend (nginx): 8888

See [system-architecture.md#infrastructure--deployment](system-architecture.md#infrastructure--deployment)

### Authentication Model

- JWT-based via Supabase GoTrue
- Roles: admin, manager, vendor
- Stored in `user.user_metadata.role`
- Currently development RLS allows all authenticated access
- Production needs vendor-scoped RLS policies

See [system-architecture.md#authentication--authorization](system-architecture.md#authentication--authorization)

---

## High Priority Issues

### 1. Missing Test Suite

- Current: 0% test coverage
- Required: 80%+ coverage with Vitest
- Effort: 40 hours
- Status: Documented in [code-standards.md#testing-requirements](code-standards.md#testing-requirements)

### 2. Error Boundaries

- Current: No React error boundaries
- Required: Crash handling with fallback UI
- Effort: 8 hours
- Status: Example code provided in [code-standards.md#missing-error-boundaries](code-standards.md#missing-error-boundaries)

### 3. RLS Policy Enforcement

- Current: All authenticated users can access all data
- Required: Vendor-scoped access for production
- Effort: 12 hours
- Status: Policies documented in [system-architecture.md#row-level-security-rls](system-architecture.md#row-level-security-rls)

### 4. Missing CI/CD Scripts

- Current: Scripts referenced but not found
- Required: prod-build.sh, prod-down.sh, db-backup.sh
- Effort: 6 hours
- Status: Documented in [system-architecture.md#ci-cd-pipeline](system-architecture.md#ci-cd-pipeline)

See [code-standards.md#identified-improvements](code-standards.md#identified-improvements) for complete list

---

## Medium Priority Improvements

1. Code splitting & lazy loading (6 hours)
2. Type safety improvements (8 hours)
3. Duplicate function consolidation (4 hours)
4. Real-time sync with Supabase subscriptions (16 hours)
5. Accessibility improvements - WCAG AA (12 hours)
6. Performance optimization & profiling (8 hours)
7. Offline support with service worker (20 hours)
8. Dark mode implementation (6 hours)

**Total**: 80+ hours of development

---

## Unresolved Questions (30 total)

**10 Product/Business Questions**:
- Should Timer component be active?
- Production RLS granularity?
- PDF export planned?
- Mobile support required?
- Offline sync needed?
- Multi-tenant support?
- Soft deletes for recovery?
- Rate structure (per-project or global)?
- Approval notifications?
- External integrations?

**10 Technical/Architecture Questions**:
- Multi-tenant architecture?
- Real-time WebSocket sync?
- Audit logging needed?
- Soft deletes implementation?
- Redis caching strategy?
- API rate limiting sufficient?
- API versioning needed?
- GraphQL alternative?
- Separate reporting database?
- Vendor availability tracking?

**10 Code/Development Questions**:
- Timer component usage?
- Supabase key handling?
- Real-time subscriptions?
- Deployment scripts location?
- SSL setup process?
- Testing framework (jest/vitest)?
- Error boundary placement?
- Code splitting strategy?
- Remaining `any` types?
- Bundle size optimization?

See each documentation file for full questions

---

## Making Changes to Documentation

1. Keep files focused on specific audience/topic
2. Cross-reference instead of duplicating content
3. Update "Last Updated" date at top of each file
4. Update this README if adding new sections
5. Keep unresolved questions in relevant doc
6. Link to specific sections with proper markdown anchors
7. Use absolute file paths in cross-references

---

## Git Workflow

Documentation files are tracked in version control:
- Commit documentation changes with meaningful messages
- Create PRs for major documentation updates
- Include "docs:" prefix in commit messages
- Tag documentation milestones with versions

---

## Contact & Questions

For documentation clarifications or improvements:
1. Check if question is in "Unresolved Questions" section
2. Review related documentation files
3. Open issue or discussion if documentation is unclear
4. Submit PR with documentation improvements

---

**Documentation Suite Last Updated**: 2025-12-20
**Total Coverage**: All major system components
**Status**: Production-ready for reference
