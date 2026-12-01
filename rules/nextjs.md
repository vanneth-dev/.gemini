---
paths:
  - "**/next.config.*"
  - "**/app/**/*.{ts,tsx}"
  - "**/src/app/**/*.{ts,tsx}"
  - "**/middleware.ts"
  - "**/proxy.ts"
---

# Next.js (App Router)
Applies only when package.json has `next`. React shared, JS/TS and Frontend rules also apply. Before writing Next.js code, read the matching page in `node_modules/next/dist/docs/` (version-matched); else context7.
- Layout: `app/` holds routes, layouts, `loading.tsx`, `error.tsx`, `not-found.tsx` only; logic in `features/`, shared in `components/ui` and `lib/`. Private folders `_x` and route groups `(x)` per the docs.
- Server Components by default. `'use client'` only for state, effects, browser APIs or event handlers, pushed to the smallest leaf. Pass serializable props only.
- Data: fetch on the server in Server Components with native `fetch` (Next caching and revalidation need it, not Axios) in server-only feature services; call the data layer directly, never your own Route Handlers from the server. Parallel fetches with `Promise.all`; stream slow parts with Suspense and `loading.tsx`. TanStack Query only for client-side interactive data (prefetch on the server and hydrate when used).
- Caching: use the installed version's documented model (`use cache` with `cacheLife`/`cacheTag`, or `fetch` cache and `revalidate`); after mutations revalidate exact tags or paths.
- Server-only: data access, tokens and secrets in modules marked `import 'server-only'`. Only `NEXT_PUBLIC_*` reach the client, and they are public.
- Auth: session in HttpOnly cookies; verify in a data access layer on every server read and inside every Server Action and Route Handler. `proxy.ts`/`middleware.ts` only for redirects, never the only check.
- Server Actions and Route Handlers: validate input with the feature schema, check auth and ownership, return safe errors, keep them thin and call services (backend rules apply).
- Client API calls use the Axios `publicApi`/`privateApi` from `lib/http` (React shared rule), never imported by server code; the browser never calls third-party APIs with secret keys.
- Optimize: `next/image` with sizes, `next/font` (Kantumruy Pro for Khmer), `next/dynamic` for heavy client parts, no hydration mismatches (no `Date.now()` or `window` in server render), check bundle output before adding a dependency.
- Tests: Vitest or Jest + Testing Library for client components, hooks and services; Playwright e2e only if the repo has it. Run `npx tsc --noEmit`, lint, and `next build` for route or config changes.
