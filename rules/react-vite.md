---
paths:
  - "**/vite.config.*"
  - "**/src/**/*.{ts,tsx,jsx}"
---

# React + Vite (web)
Applies only when package.json has `vite` and `react`, without `next` or `expo`. React shared, JS/TS and Frontend rules also apply.
- Layout: `src/app` (entry, providers, router), `src/features`, `src/components/ui`, `src/lib`. `@/` alias in both tsconfig and vite config.
- Routing: the repo's router (React Router or TanStack Router). Route-based splitting with `lazy` + Suspense; route error boundary and 404; private routes guarded in one layout.
- Auth: prefer HttpOnly cookie sessions (`privateApi` sends credentials); if bearer tokens are required, access token in memory only, never localStorage. No `dangerouslySetInnerHTML` with user data.
- Env: only `VITE_*` reach the browser and are public. Read env once in `lib/http/config.ts` or a typed config module.
- Bundle: lazy-load heavy widgets, check build output before adding a dependency, split vendor chunks only when measured. Size and lazy-load images.
- UI: responsive from 360px up, no horizontal scroll; design defaults from the Frontend rule.
- Tests: Vitest + Testing Library; mock the network at the http client (MSW if installed). `npx vitest run <file>`, then `npx tsc --noEmit` and lint.
