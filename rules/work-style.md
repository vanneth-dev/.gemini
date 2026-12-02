# Work Style & Safety

## Debugging
- Reproduce -> read real error -> find root cause -> smallest fix -> verify. State what caused it.
- Separate confirmed cause from guess. No random config/package changes or silent workarounds.
- 1-sentence change: just do it. 3+ files or unclear design: short plan first (3–6 bullets, approach, risks).

## Git & Safety
- Branch per change; never commit on `main`/`master`. Preserve uncommitted/unrelated work.
- Ask before: committing, pushing, deploying, force-pushing, rewriting history, deleting data, touching production, or destructive DB commands (`migrate:fresh`, `db:wipe`, drop, truncate).
- DB migrations must be additive and reversible, with indexes and transactions considered.

## Security (always)
- Verify auth, authorization, input validation, SQLi, XSS, CSRF, uploads, rate limits, secrets, least privilege. Never hardcode secrets or bypass security controls.
