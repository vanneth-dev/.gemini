---
paths:
  - "**/Dockerfile*"
  - "**/docker-compose*.{yml,yaml}"
  - "**/nginx*.conf"
  - ".github/**"
  - "**/ecosystem.config.*"
  - "**/*.{tsx,vue,component.ts,component.html}"
---

# DevOps
- Read existing config first. Validate before reload (`nginx -t`, `docker compose config`); reload PM2 with `pm2 reload`, not restart. Give a rollback step for risky changes.
- Small VPS: save CPU and RAM, size PM2 instances to memory, gzip and static caching in Nginx, cached build layers. No extra open ports. Secrets in env, never in images or git.
- CI: build, test, lint and dependency audit on every PR; reproducible builds (lockfile installs like `npm ci`/`composer install`, pinned image tags). Deploys: health check before switching traffic, keep the previous release for rollback. Production deploys only with my approval.
- Monitoring: a `/health` endpoint, error tracking and basic metrics where the stack has them; no new paid service without approval.
- Pick the simplest fit; Docker or Kubernetes only when needed.

# Frontend
- Respect the installed framework version. Feature folders (`features/x/{components,hooks,api,types,schemas}`); shared UI in `components/ui`. Never restructure without approval.
- Reuse existing components and tokens. No new state or styling library without a reason.
- Performance: no duplicate or waterfall fetches, dedupe/cache requests, lazy-load heavy parts, avoid needless re-renders.
- Every data view handles loading, empty and error; errors show a safe, clear message.
- Accessible and responsive: labels, keyboard, visible focus, no horizontal scroll on phones.
- Style defaults: tokens as CSS variables (Tailwind `@theme` when used), neutral surfaces, one accent, `rounded-sm` (2–4px), no shadows except menus and dialogs, thin borders only where needed, text-sm body. Khmer via Kantumruy Pro in the font stack (`next/font` in Next.js); keep the project's English font.
