---
paths:
  - "**/*.{tsx,jsx}"
  - "**/hooks/**/*.ts"
  - "**/api/**/*.ts"
  - "**/lib/**/*.ts"
---

# React (shared: Vite, Next.js, Expo)
Applies only when package.json has `react`. The framework rule (react-vite, nextjs, react-native-expo) adds specifics; follow installed versions and official docs.

## Architecture
- `features/x/{components,hooks,api,types,schemas,utils}`; shared UI in `components/ui`; shared config, http and utils in `lib/`. Routes stay thin. Features never import another feature's internals.
- Strict TS, `@/` alias. Components PascalCase, one per file; hooks `useX.ts`; services `x.service.ts`. Extract on the third repeat; no abstraction with one user.

## Icons
- Before designing UI, check package.json for icon libraries and their installed versions. Existing library wins; never mix a second one in. Otherwise follow the CLAUDE.md icon rule (no forced default; e.g. Lucide via `lucide-react` / `lucide-react-native`, or custom SVG components in `components/ui/icons`). Install or upgrade only a verified latest stable, compatible version, after my explicit approval (CLAUDE.md UI design).
- One `Icon` wrapper or token set in `components/ui`: sizes 16/20/24, `strokeWidth` 1.75 or 2 project-wide, color `currentColor` from theme tokens. Icon-only buttons get an accessible label; decorative icons are hidden from screen readers.

## API layer (one place)
- Axios is the client-side HTTP client (Vite, Expo, Next.js client code). `lib/http/`: `config.ts` (base URL from env config, timeout, default headers), `endpoints.ts` (every API path, no URL strings elsewhere), `client.ts` (`createClient()` shared by both instances, response interceptor maps errors to one `ApiError`), `publicApi` (axios instance, never attaches user auth) and `privateApi` (axios instance, request interceptor attaches auth).
- `privateApi` response interceptor on 401: one shared in-flight refresh (via `publicApi`), retry the request once (`_retry` flag), then clear the session and send to login. Never loop.
- Feature services (`features/x/api/x.service.ts`) call the instances, return `response.data` validated with the feature schema. UI never calls axios or `fetch` directly; it uses feature hooks (TanStack Query wrapping the services).
- API keys and client secrets stay on the backend. Client env vars are public.

## Hooks and performance
- Rules of Hooks; shared logic in custom hooks. No effect for derived values or data fetching; derive in render.
- Measure (React Profiler) before optimizing. With React Compiler enabled, skip manual memo; otherwise `useMemo`/`useCallback`/`React.memo` only on measured hot paths or stable props for memoized children.
- `useTransition`/`useDeferredValue` for heavy updates driven by typing or filtering.
- Local state first, then context, then a store; no global state for server data.

## Data fetching
- Client server-state via TanStack Query: query keys per feature (`xKeys`), sensible `staleTime`, mutations invalidate exact keys. Use `useInfiniteQuery` or paginated queries, and prefetch on hover or route intent.
- Independent requests in parallel (`useQueries`, `Promise.all`); no waterfalls, no duplicate requests.
- Every data view handles loading, error, empty and success.

## Security and quality
- Validate user input (feature schema) before submit and API responses at the service layer. UI hides by role; only the server enforces.
- Errors show a safe message; log via the project logger; error boundaries at route level.
- Accessible: labels, roles, keyboard or screen-reader support. Tests for hooks, services and forms with Testing Library, querying by role and label.
