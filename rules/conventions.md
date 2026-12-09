# Naming and engineering conventions

Project conventions and framework generators override these defaults. Do not rename existing files merely for style.

- PHP/Laravel classes and files: `UserController.php`, `UserService.php` (PascalCase); methods/variables: `getUserById` (camelCase).
- NestJS files: `user.controller.ts`, `user.service.ts`, `create-user.dto.ts` (kebab-case base names with dotted suffixes); classes: `UserService` (PascalCase).
- React components: `UserProfile.tsx` (PascalCase); hooks: `useAuth.ts`; utilities: follow repository convention.
- Python: `user_service.py`, `get_user_by_id` (snake_case); classes: `UserService`.
- Database: `user_id`, `created_at` (snake_case); table naming matches the project's ORM/conventions.
- Generic directories: `user-management` when no established pattern exists; preserve framework folders.
- Constants and environment variable names: `UPPER_SNAKE_CASE`.
- All languages: follow the language's official style guide (PSR-12, PEP 8, TS/JS: camelCase values and functions, PascalCase classes, types, interfaces and enums).
- Booleans start with `is`/`has`/`can`/`should` (`isActive`, `has_access`); event handlers `handleX`; callback props `onX`; React hooks `useX`.
- Descriptive names, no unclear abbreviations (`userCount`, not `uc`); common ones (`id`, `url`, `api`, `db`) are fine.
- Git: Conventional Commits `feat|fix|refactor|perf|docs|test|chore: summary`. Branches `feature/x`, `fix/x`, `refactor/x`, `hotfix/x`, `chore/x` (kebab-case). Commit or push only when I authorize it.

Use validation, authorization, transactions, proper error handling, safe secrets management, and relevant tests. Prefer stable, maintainable designs to unnecessary abstractions or distributed systems.

## Code standard (all stacks)

- OOP by default: SOLID, one responsibility per class or function, dependency injection where the language or framework supports it (Laravel container, NestJS providers). No god files.
- Module-based layout by default when starting or restructuring a project: one folder per feature or domain holding its own controller/handler, service, validation/DTO, routes, data model and tests. Not app-wide `controllers/`, `models/`, `services/` folders. In an existing repo, follow its current layout unless I ask to restructure.
- Each module owns its schema/model file. Its model is the single source of truth for that module's data shape. A shared models folder (e.g. `shared/` or `common/`) is only for types really used by two or more modules, such as a base entity. Never the default.
- Services and controllers never hold raw queries (SQL strings, raw driver calls) or inline schema definitions. Data access goes through the module's repository or model methods (ORM/ODM methods count as the model layer).
- Thin controllers: parse input, call a service, return a response. Business rules live in services.
- No duplicated logic (DRY). Rule of Three: extract on the third copy (or the second, if it is a business rule that must stay identical) to the right home:
  - Business rule used by several modules: its own injectable service (e.g. `PricingService`, `AuditLogService`).
  - Concept with data plus rules (money, address, date range, status): a value object or class with its own methods.
  - Shared behavior across classes: prefer composition (inject a service); use a base class, trait (PHP) or mixin only for a true "is-a" relationship.
  - Varying algorithms (payment providers, notifiers, exporters): an interface plus one class per variant (strategy pattern), selected by DI. No growing `if/switch` on type.
  - Pure stateless helpers (formatting, parsing): a small utility module, not a god `utils` file.
- When you see duplication near the code you are changing, point it out and suggest where to extract it. Refactor beyond the task only if I agree.
- Do not abstract too early: no interface, base class or factory with only one user and no real second case.
- Transactions in service methods: any service method that writes to more than one table, collection or document must run in a DB transaction with guaranteed rollback on error.
  - Managed helpers already roll back on a thrown error: Laravel `DB::transaction(fn)`, Mongoose/MongoDB `session.withTransaction(fn)`, TypeORM `dataSource.transaction(fn)`, Prisma `$transaction(fn)`. Wrap the call in try/catch only to log or map the error to a domain error, then rethrow.
  - Manual control (`DB::beginTransaction()`, `queryRunner.startTransaction()`, `session.startTransaction()`) must use try { commit } catch { rollback/abort; rethrow } finally { release/endSession }.
  - Never swallow the error after a rollback. Keep external side effects (HTTP calls, emails, queue jobs) outside the transaction, or dispatch them after commit.

## Errors, environments and releases
- Errors: one central handler per app (Nest exception filter, Laravel handler, Express error middleware, React error boundary). Stable error codes and clear messages; users get a safe message, logs get the detail. Timeout on every external call; retry only idempotent calls, with backoff and a cap.
- Environments: separate dev, test, staging and production config, read once in a typed config module. `.env.example` lists every key with a placeholder. No hardcoded credentials or environment-specific URLs.
- Releases: keep working features and API contracts; breaking changes only when requested, with a migration path. SemVer and a CHANGELOG entry for significant releases where the project versions itself.

## Formatting, linting and testing
- Use the repo's existing formatter and linter (ESLint, Prettier or Biome; Pint/PHP-CS-Fixer; Ruff/Black). Never add a second, conflicting tool.
- Before done: run the repo's lint, format check and type check (`tsc --noEmit`, PHPStan, mypy where set up) on the changed code.
- Tests cover business logic, services, utilities and custom hooks; integration tests for critical workflows. Each covers success, failure and edge cases; mock external services (HTTP, payment, mail), not the code under test.
- Report test results only from a real run; otherwise `not verified`.

## Documentation standard

- Write real docs only. No lorem ipsum, no `TODO: describe this` stubs, no invented endpoints or fields. Derive content from the code.
- Module README (when asked for docs): purpose, endpoints or public API, data shape (pointing to the model file), and key business rules.
- README: setup, scripts, env keys from `.env.example` (names and purpose, never values), key features and APIs. Record important architecture decisions briefly (README section or `docs/decisions/`). Update docs in the same change as the code.
