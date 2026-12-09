# Learnings Log

Unified cross-session learning log for Antigravity (App & CLI). Newest entries at the bottom.
Search this file at the start of non-trivial tasks (`grep -i -B1 -A6 -E "<keywords>" ~/.gemini/learnings/LEARNINGS.md`).
Update an existing entry and increment `Seen` instead of adding duplicates.

---

## 2026-11-11 — Third-party installs are blocked by the permission classifier; hand the command to the user
- **Type:** fix
- **Category:** tooling
- **Scope:** global
- **What happened:** `claude plugin install claude-mem@thedotmack` and `npm install -g omniroute` were denied in auto mode with reason "Code from External". The user ran both successfully manually.
- **Lesson:** For third-party plugin or global npm installs, vet the package first, then give the user the exact install command instead of retrying.
- **Why:** The denial is deliberate; retrying wastes turns.
- **Seen:** 2

## 2026-11-11 — npm on this machine skips install scripts unless allowed
- **Type:** fact
- **Category:** tooling
- **Scope:** global
- **What happened:** `npm install -g omniroute` (npm 11.20, Node 26.13) finished with "install scripts not yet covered by allowScripts" for 7 packages.
- **Lesson:** After a global npm install, check whether the tool actually runs; if native parts are missing, re-run with the `--allow-scripts=<names>` list npm prints.
- **Why:** Packages with native binaries can install "successfully" but fail at start.
- **Seen:** 1

## 2026-11-11 — Do not self-modify permission allow rules; leave it to the user
- **Type:** fix
- **Category:** workflow
- **Scope:** global
- **What happened:** Merging `permissions.allow` into settings was blocked as Self-Modification.
- **Lesson:** Never add permission allow rules automatically; let the user approve/configure permissions directly.
- **Why:** Widening agent permissions is strictly the user's decision.
- **Seen:** 1
