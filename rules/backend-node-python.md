---
paths:
  - "**/*.module.ts"
  - "**/*.controller.ts"
  - "**/*.service.ts"
  - "**/*.py"
  - "**/main.ts"
---

# NestJS / Express / FastAPI
- Read package.json or pyproject once for versions and scripts. Follow the existing structure; never restructure without approval.
- Performance first: per request path, no N+1, unbounded lists, blocking calls or repeated external calls. Paginate, select needed columns, batch, cache where it pays.
- Layout per domain module: `x.controller.ts` → `dto/*.dto.ts` (validation) → `x.service.ts` (logic) → `x.repository.ts` or the ORM model (data). One entity per model/schema file.
- NestJS: DI providers, `ValidationPipe` with class-validator DTOs, guards for authz, exception filters, no circular deps. Transactions: `dataSource.transaction()` / Prisma `$transaction()` / Mongoose `session.withTransaction()`.
- Express: routes → controllers → services, schema validation middleware (zod/joi as installed), one central error handler, `next(err)`, never swallow.
- FastAPI: thin routers, Pydantic request/response models, services via `Depends`, async I/O only on the event loop, sessions closed in a dependency with rollback on error.
- Errors: throw typed/domain errors in services; map to HTTP in filters/handlers. Clients get safe messages, never stack traces.
- Logs: the project's structured logger (Nest Logger/pino/winston, Python `logging`/structlog) with context; no `console.log`/`print` left in.
- Config from env via the config module. No secrets in code.
- Tests: unit for services (mock repos), integration for key endpoints (supertest/httpx `TestClient`). Run one file with the project's runner (jest/vitest/pytest).
