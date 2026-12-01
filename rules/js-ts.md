---
paths:
  - "**/*.{ts,tsx,js,jsx,mjs}"
---

# JS / TS
- Read package.json "scripts" once; use the project's own scripts and installed libraries before adding one.
- ES modules. TypeScript strict: no `any`; use `unknown` and narrow. Types in `*.types.ts`, schemas in `*.schema.ts`, reused, not redeclared.
- Small single-purpose functions and components. Extract on the third repeat. Classes only where state or polymorphism earns them; otherwise plain functions.
- `async/await`; catch at the edges (handlers, API calls), rethrow or map, never swallow. `Promise.all` for independent calls.
- No `console.log` left in; use the project's logger.
- Tests: vitest/jest unit tests for logic. Run one file: `npx vitest run path` or `npx jest path`.
- After edits: `npx tsc --noEmit` and the project lint script.
