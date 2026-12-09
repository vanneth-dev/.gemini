# Living Preferences Profile (UI/UX, Code Style & Standards)

Maintained automatically by Antigravity (App & CLI) via the `self-improving` skill.
Read the relevant section before designing UI, writing new modules, or refactoring.
Update in place whenever the user expresses a standing preference, approves a design/pattern, or corrects an output.

---

## 1. UI & UX Taste
- **Aesthetic:** Clean, minimal, professional, easy on the eyes. Soft neutral surfaces, one primary accent used sparingly; extra colors only for semantic meaning (status, category, charts). No gradients, rainbow palettes, or decorative pastel cards.
- **Color Palette (Default Light / Dark Tokens):**
  - Light: surface `#FFFFFF`, subtle `#F5F5F5`, deeper `#EAEAEA`, border `#DDE2D9`, strong border `#848F8A`, text `#13201E`, soft `#3D4B48`, faint `#5A6966`, primary navy `#1F3F6E` (hover `#17325A`), accent tint `#CFE0F4`.
  - Dark: surface `#171C1A`, subtle `#1E2422`, border `#303836`, text `#E6EBE7`, soft `#B9C2BD`, primary `#9DC0EE`.
  - Always define colors, radii, borders, and spacing via CSS variables / project tokens (no one-off hex values in components).
- **Typography:** Keep the repo's English font (fallback: `Inter` for body/dashboards, `Playfair Display` for storefront headings). Khmer text always uses `Kantumruy Pro` in the font stack. Sentence case (no tracked uppercase labels), `text-sm`/`text-xs`, `font-medium` labels, `font-semibold` headings.
- **Layout & Geometry:** Spacing scale `4/8/12/16/24px`; controls `40px` tall (`36px` small); table cells `px-4 py-3`. Small radius (`2–4px`, `rounded-sm`; square for dashboards; full round only for avatars/pills/icon buttons).
- **Components:**
  - Flat cards with thin border if needed, no shadow (at most `0 1px 3px rgb(25 40 35 / 0.04)`), no nested cards.
  - Flat tables: light gray header (`12px` medium soft text), thin row separators, subtle hover, right-aligned tabular numbers, horizontal scroll contained on small screens.
  - React UI: prefer existing house components first, then Base UI primitives when compatible. Reuse existing icon library/scale/stroke.
- **Motion & States:** Quiet, fast motion (`150ms` hover; dialogs `~200ms` in / `~140ms` out; respect `prefers-reduced-motion`). Always handle loading, empty, and error states; confirm dialogs for destructive deletes; accessible contrast (`>=4.5:1` text, `>=3:1` large/controls) and keyboard focus.
- **Owner UX rules (from Claude memory, copied):**
  - Match the existing frontend look and components; changes should "fit the site", easy look, user friendly, not elaborate.
  - Sharper UI: little corner rounding. Soft, not bold, colors that don't strain the eyes; little shadow between background, nav, cards, tables.
  - Colors set by case from one central setup (tokens/config), never ad-hoc per component.
  - Feels fast like a native app: one global loading indicator on page switch, fast SSR, no per-content loaders, no skeletons.
  - Keep the large-screen UX; rework only for responsive mobile.
  - Confirm dialog (SweetAlert or similar) before every delete or refund.
  - Customer-facing errors: simple clear message saying what went wrong and how to get help; never fake/demo data in production.
  - Business values (prices etc.) admin-configurable, not hardcoded.
  - Check the project's icon library first; one size, color source and stroke per project; no mixed icon styles.
  - For design search/palettes/fonts/UX guidelines use the `ui-ux-pro-max` skill.

## 2. Code Style & Patterns
- **Paradigm:** OOP/SOLID, single responsibility, dependency injection where supported, composition over inheritance, small focused functions, no god files.
- **DRY Threshold:** Rule of Three generally; Rule of Two for shared business rules. Extract shared rules to injectable services, data+rules to value objects, growing `if/switch` variants to Strategy interfaces + DI. Never abstract prematurely for 1 use case.
- **Layering:** Thin controllers/routes (parse input -> call service -> return response). Business logic in services. Validation/DTOs before service. Data access via repository/model only (no raw SQL or inline schemas in controllers/services).
- **Naming:**
  - PHP/Laravel: `UserController.php`, `getUserById`
  - NestJS: `user.controller.ts`, `create-user.dto.ts`, `UserService`
  - React: `UserProfile.tsx`, `useAuth.ts`
  - Python: `user_service.py`, `get_user_by_id`
  - DB: `user_id`, `created_at`
  - Identifiers: booleans `is`/`has`/`can`/`should`, handlers `handleX`, callbacks `onX`, hooks `useX`, constants `UPPER_SNAKE_CASE`.
- **Comments:** Only for non-obvious "why" (1 line). No noise comments or unused code.

## 3. Architecture & Engineering Standards
- **Structure:** Modular monolith preferred over microservices. Feature/domain-based modules (controller, service, validation/DTO, routes, model, tests together). Existing repo layout always wins unless restructuring is requested.
- **Data Integrity:** Multi-write DB operations must use transactions with guaranteed rollback; keep external side effects (HTTP, email, queues) outside or after commit. Migrations must be additive and reversible with indexes considered.
- **Performance:** Performance-first design (avoid N+1, duplicate/waterfall requests, heavy bundles) without premature optimization.
- **Errors & Security:** One central error handler per app; safe user-facing messages, structured logs with context (never log secrets or PII). Timeouts on all external calls; retry only idempotent calls with capped backoff. Always check auth, RBAC, input validation, SQLi, XSS, CSRF, uploads, and rate limits.

## 4. Tooling & Workflow Preferences
- **Verification:** Run repo's linter, formatter, typechecker (`tsc --noEmit`, PHPStan, mypy, ESLint/Pint/Ruff), and targeted tests on changed code before reporting done. Report real output or `not verified`.
- **Git:** Conventional Commits (`feat|fix|refactor|perf|docs|test|chore: summary`), branch per change (`feature/`, `fix/`, `refactor/`, `hotfix/`, `chore/`). Never commit/push without explicit approval.
- **Dependencies:** Never install/upgrade global or project packages without vetting and asking approval first.
- **Browser Automation:** Do not use Playwright/browser automation or screenshots unless explicitly requested in that message (report `not verified in browser` instead).
