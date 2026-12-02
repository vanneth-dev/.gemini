# Engineering Conventions

Repo conventions and framework generators override these defaults. Never rename existing files just for style.

## Naming & Git
- PHP/Laravel: `UserController.php`, `getUserById`. NestJS: `user.controller.ts`, `create-user.dto.ts`, `UserService`. React: `UserProfile.tsx`, `useAuth.ts`. Python: `user_service.py`, `get_user_by_id`. DB: `user_id`, `created_at`.
- Booleans: `is`/`has`/`can`/`should`; handlers `handleX`; callbacks `onX`; hooks `useX`; constants `UPPER_SNAKE_CASE`.
- Git: Conventional Commits (`feat|fix|refactor|perf|docs|test|chore: summary`); branches `feature/x`, `fix/x`, `refactor/x`, `hotfix/x`, `chore/x`. Commit/push only when authorized.

## Architecture & Code Standard
- OOP/SOLID, single responsibility, DI where supported, composition over inheritance, no god files.
- Feature/domain-based modules by default (controller/handler, service, validation/DTO, routes, model, tests together). Keep existing repo layout unless asked to restructure.
- Thin controllers (parse input, call service, return response). Business logic in services. Validation before service. Data access via repository/model only (no raw SQL or inline schemas in controllers/services).
- DRY (Rule of Three; Rule of Two for shared business rules): extract shared rules to injectable services, data+rules to value objects, variants to Strategy interfaces + DI (avoid growing `if/switch`), stateless helpers to small utils. Don't abstract prematurely for 1 use case.
- Performance first: efficient queries/algorithms, avoid N+1 and duplicate requests; no premature optimization.
- Multi-write DB operations must use transactions with guaranteed rollback (`DB::transaction`, `session.withTransaction`, `$transaction`, or `try/commit/catch rollback/rethrow/finally release`). Keep external side effects (HTTP, email, queues) outside or after commit.

## Errors, Env, Testing & Docs
- One central error handler per app; safe user messages, structured logs with context (never log secrets/PII). Timeouts on all external calls; retry only idempotent calls with capped backoff.
- Typed config per env; `.env.example` lists keys with placeholders only.
- Use repo's existing linter/formatter/typechecker (`tsc --noEmit`, PHPStan, mypy, ESLint/Pint/Ruff) and run on changed code before done.
- Tests for business logic, services, utils, hooks, and critical workflows (mock external services, not code under test). Report only real run output, else `not verified`.
- Docs: real content derived from code only (no stubs/placeholders).
