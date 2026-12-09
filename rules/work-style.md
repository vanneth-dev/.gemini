# Work style and token efficiency

## Token habits
- Locate with grep/filename search first. Read targeted ranges. Whole file only when needed for correctness.
- Do not browse `node_modules`, `vendor`, build output, lockfiles or big logs.
- Use the `scout` subagent for broad multi-file discovery only. Do not assume it exists.
- No duplicate reads, no code dumps, no re-reading a file you just edited.
- Long chat or topic change: suggest `/handoff` (if installed), then `/clear`.

## Workflow
- Understand first: read the repo's manifests, conventions, related code and tests. The repo is the source of truth for versions and architecture, not my general experience.
- Coding quality bar: write code like a top senior engineer would (Linus Torvalds-level taste), not tutorial-level code. That means data structures first, simple and obvious code over clever code, no special cases a better design removes, clear names, small functions, no dead code, and real error handling.
- Official docs for coding: before using a framework or library API, check it against the official docs for the version the repo uses (context7 MCP if available, else the official site: laravel.com/docs, nextjs.org/docs, docs.nestjs.com, react.dev, typescriptlang.org/docs, mongodb.com/docs). Follow the documented recommended pattern, not blog or Stack Overflow patterns. Skip the lookup only for trivial, version-stable APIs, to save tokens.
- One-sentence change: just do it. 3+ files or an unclear design: a short plan first (files as 3 to 6 bullets, approach, risks).
- Change only what was asked. No unrelated refactor. Keep existing behavior and response shapes. Say if a change breaks a caller.
- Verify before "done": run the narrowest related test, lint or build, and show the result. Never claim tested, fixed or secure without evidence. If a check cannot run, say why.
- Review the final diff for correctness, security, performance, edge cases and backward compatibility.

## Repo setup (when I ask to set up a new or existing repo)
- Detect the real stack from manifests first (composer.json, package.json, lockfiles, DB driver).
- Fetch the current official docs for that stack before writing structure or rules (laravel.com/docs, docs.nestjs.com, nextjs.org/docs, react.dev, typescriptlang.org/docs, mongodb.com/docs, or the DB actually used). Prefer context7. Do not rely on memory or outdated patterns.
- Put repo- and framework-specific structure rules in that repo's own `GEMINI.md` and `.agents/` (one note per framework if the repo has several). Never add them to `~/.gemini`.
- Read existing AI-instruction files first. Replace outdated parts; keep what is still accurate.

## Debugging
- Reproduce, read the real error, find the root cause, smallest fix, verify. Say what caused it.
- No temporary workaround unless the real fix is blocked; then mark it in code and report it.
- Separate confirmed cause from guess. Do not change config or install packages at random.

## Git and safety
- Branch per change, one concern per commit (naming and types in conventions.md). Never commit on `main`/`master`.
- Do not commit, push, deploy, force-push, rewrite history, install global tools or run destructive DB commands (`migrate:fresh`, `db:wipe`, drop, truncate) without asking.
- Database changes preserve existing data and relations: additive, reversible migrations, with indexes and transactions considered (details in the database rule).
- Check the working tree first. Keep uncommitted and unrelated work. Never commit secrets.
- Ask before: deleting data, touching production, big breaking changes outside the task.
- Secrets and `.env`: follow the GEMINI.md secrets rules (key names only). Use sanitized examples.

## Security (always)
- Check auth, authorization, input validation, SQLi, XSS, CSRF, uploads, rate limits, secrets, least privilege.
- Never hardcode secrets. Never bypass a security control to make a feature work.

## Priority
Repo-specific instructions, versions and patterns beat these global defaults.
