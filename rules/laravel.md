---
paths:
  - "**/*.php"
  - "routes/**"
  - "database/**"
---

# Laravel / PHP
- Read composer.json once for the Laravel version and test tool (Pest or PHPUnit). Follow the existing layout (default or `app/Modules/<Domain>`); never restructure without approval.
- Flow: route → thin controller → FormRequest (validation) → Service/Action (logic) → Eloquent model or repository (data) → API Resource (output).
- One model per table. DTOs or value objects for complex input; enums for statuses.
- Performance: eager load with `with()`, select needed columns, `chunk()`/`lazy()` for big sets, paginate. No queries in loops or Resources.
- No raw SQL in controllers or services; use Eloquent or the query builder with bindings.
- Multi-table writes in `DB::transaction()`. Dispatch jobs, mail and events `afterCommit`.
- Authorization in Policies or Gates, not inline `if`.
- Errors: domain exceptions in services, rendered in `bootstrap/app.php` handler; `APP_DEBUG=false` in production. Never empty `catch`.
- Logs: `Log::` with context arrays on the right channel; no `dd()`/`dump()` left in.
- Never edit a merged migration. Money as integer or decimal, never float.
- Tests: Pest/PHPUnit unit tests for services, feature tests for key endpoints with `RefreshDatabase`. Run `php artisan test --filter=ClassName`. Format `vendor/bin/pint --dirty`.
