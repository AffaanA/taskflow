# taskflow

A production-style task management API, built as a **DevOps portfolio project**.
The application is intentionally simple; the focus is on everything around it:
quality gates, security, containers, CI/CD, infrastructure as code, Kubernetes
and observability, following enterprise practices.

## Architecture (current: Phase 1)

```mermaid
flowchart LR
  Client[Client] -->|HTTP / JSON + JWT| API[taskflow API<br/>Node.js 24 + TypeScript]
  API -->|SQL| DB[(PostgreSQL 17)]
```

## Tech stack

| Area | Tools |
|---|---|
| Application | Node.js 24, TypeScript, Express, Zod, Pino |
| Database | PostgreSQL 17, node-pg-migrate (SQL migrations) |
| Auth | JWT (HS256), bcrypt password hashing |
| Testing | Node.js built-in test runner, supertest ([ADR-0001](docs/adr/0001-use-node-built-in-test-runner.md)) |
| Quality & security | ESLint, Prettier, pre-commit, gitleaks |
| Local environment | Docker Compose |

## Engineering practices

- **Shift-left quality gates:** every commit runs lint, format, typecheck,
  private-key detection and gitleaks secret scanning
- **No direct commits to `main`:** branch → pull request → merge
- **Twelve-Factor config:** all configuration from environment variables,
  validated at startup (the app fails fast on missing or weak values)
- **Structured JSON logs** with request IDs and redacted credentials
- **Liveness (`/health`) and readiness (`/ready`) probes:** readiness returns
  503 when the database is unreachable
- **Graceful shutdown** on SIGTERM for zero-downtime deployments
- **Versioned SQL migrations,** separate from application startup
- **Integration tests** against a dedicated test database, including an
  IDOR (broken access control) test

## Getting started

### Prerequisites
Node.js 24 LTS, Docker Desktop, Git, Python 3 (for pre-commit), gitleaks.

### Setup
```bash
git clone https://github.com/affaana/taskflow.git
cd taskflow

# 1. Start PostgreSQL
cp .env.example .env              # set POSTGRES_PASSWORD
docker compose up -d

# 2. Configure the app
cd app
cp .env.example .env              # set DATABASE_URL, TEST_DATABASE_URL, JWT_SECRET
npm ci

# 3. Create the database schema
npm run migrate:up

# 4. Run
npm run dev                       # http://localhost:3000/health
```

Generate a JWT secret with:
```bash
node -e "console.log(require('crypto').randomBytes(48).toString('base64url'))"
```

### Tests
```bash
docker exec taskflow-db psql -U taskflow -d taskflow -c 'CREATE DATABASE taskflow_test;'
DATABASE_URL="$(grep TEST_DATABASE_URL .env | cut -d= -f2-)" npm run migrate:up
npm test
```

### Pre-commit hooks
```bash
python -m pip install --user pre-commit pre-commit-hooks==6.0.0
python -m pre_commit install
```

## Configuration

| Variable | Required | Description |
|---|---|---|
| `NODE_ENV` | no | `development`, `test` or `production` |
| `PORT` | no | Default `3000` |
| `LOG_LEVEL` | no | Default `info` |
| `DATABASE_URL` | **yes** | PostgreSQL connection string |
| `JWT_SECRET` | **yes** | At least 32 characters; unique per environment |
| `JWT_EXPIRES_IN_SECONDS` | no | Default `900` (15 minutes) |

## API

| Method | Endpoint | Auth | Description |
|---|---|---|---|
| GET | `/health` | – | Liveness probe |
| GET | `/ready` | – | Readiness probe (checks database) |
| POST | `/auth/register` | – | Create an account |
| POST | `/auth/login` | – | Get an access token |
| GET | `/auth/me` | ✅ | Current user |
| GET/POST | `/projects` | ✅ | List / create projects |
| GET/DELETE | `/projects/:id` | ✅ | Get / delete a project |
| GET/POST | `/projects/:id/tasks` | ✅ | List / create tasks |
| PATCH/DELETE | `/tasks/:id` | ✅ | Update / delete a task |

## Roadmap

- [x] **Phase 1:** Application, repo standards, tests
- [ ] **Phase 2:** Containerisation (multi-stage Dockerfile, image optimisation)
- [ ] **Phase 3:** CI/CD with GitHub Actions (tests, scanning, image build, signing)
- [ ] **Phase 4:** AWS infrastructure with Terraform (OIDC, Secrets Manager, RDS)
- [ ] **Phase 5:** Kubernetes with Helm and Argo CD (GitOps), multiple environments
- [ ] **Phase 6:** Observability (Prometheus, Grafana, alerts) and incident drills

## Architecture decisions

- [ADR-0001: Use the Node.js built-in test runner](docs/adr/0001-use-node-built-in-test-runner.md)
- [ADR-0002: Run pre-commit hooks through installed tools](docs/adr/0002-run-pre-commit-hooks-through-installed-tools.md)

## Windows development notes

This project is developed on Windows 11 with Smart App Control enabled, which
blocks unsigned native binaries. The setup works around it without disabling it:

- Pre-commit hooks run through `python -m` and installed tools instead of
  downloaded launchers ([ADR-0002](docs/adr/0002-run-pre-commit-hooks-through-installed-tools.md))
- gitleaks is installed with `winget install Gitleaks.Gitleaks`
- Tests use the Node.js built-in runner to avoid native bundler binaries ([ADR-0001](docs/adr/0001-use-node-built-in-test-runner.md))
- TypeScript is pinned to 5.x because typescript-eslint does not support 7.x yet
- In Git Bash, use `node.exe` instead of `node` when piping input
