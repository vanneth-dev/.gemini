---
name: nextjs-fullstack
description: Implement or debug Next.js App Router frontend and backend features, including React UI, route handlers, server actions, and database integration. Use for repository development rather than hosted site generation.
---

# Next.js full-stack development

Read repository guidance and package scripts first. Search the requested route, component, service, or failing test; trace only the relevant call path. Preserve installed versions and established architecture.

For framework behavior, look for version-matched docs under `node_modules/next/dist/docs`. Read only the relevant page. If unavailable or insufficient, use connected Context7 or official framework documentation with the installed version; avoid duplicate searches across providers.

For UI work, inspect a nearby component and existing design tokens. Keep Server Components as the default, placing interactive state in the smallest practical client boundary. Preserve loading, empty, error, responsive, keyboard, and localized states relevant to the feature. Verify meaningful visual changes in the available browser.

For backend work, follow the existing authentication and data-access path. Validate untrusted input at the server boundary; enforce authorization for the specific resource. Keep credentials and server modules out of client imports. For money, inventory, retries, or webhooks, inspect existing transaction/idempotency behavior before changing mutations. Use isolated test data.

For runtime failures, use connected Next DevTools MCP to inspect the running development server's errors and routes when that evidence helps. Otherwise use targeted logs or reproduction commands. Do not start duplicate dev servers or install a second browser integration when one is already available.

Verify the affected behavior with the narrowest meaningful test, then required type/lint/build checks based on the change and repository rules. Broaden after failures or unresolved concerns. Do not run every integration test for a cosmetic edit.

Keep tool output bounded and expand only when needed to diagnose a failure. Avoid whole-codebase ingestion and unnecessary delegation. Finish with the result, checks performed, and any unresolved limitation.
