## Cloud Second Brain Protocol (Cross-Agent Sync)

Shared across **Antigravity App**, **Antigravity CLI (`agy`)**, **Claude Code**, and **Codex** via the `second-brain` MCP server (Supabase `pgvector` + local cache `~/.second-brain-cache/memories.json`).

- **Skip for trivial chat:** Do NOT call `brain_search` / `brain_profile` for greetings, basic syntax questions, or one-off lookups.
- **Before non-trivial UI, coding, architecture, or debugging tasks:**
  - Call `brain_profile` when starting a new UI/feature/architecture task to recall the user's latest cross-agent preferences & decisions (uses local cache first).
  - Call `brain_search` for specific bugs, past project decisions, or domain context (local cache first, `pgvector` fallback).
- **Capture while working (`brain_save`):** Save distilled, reusable learnings immediately when the user:
  - Expresses UI/UX taste or approves/tweaks a design (`category: "preference"`, tags e.g. `["ui-ux"]`)
  - States a coding style, pattern, or engineering standard (`category: "preference"` or `"decision"`, tags e.g. `["code-style", "architecture"]`)
  - Makes a project/stack/schema decision or solves a tricky non-obvious bug (`category: "decision"` or `"fact"`, tags e.g. `["project:<name>", "fix"]`)
- **Keep it clean & safe:** Save concise, reusable takeaways (not raw logs or code dumps). NEVER save secrets, API keys, passwords, tokens, or `.env` values.
- **Two-tier sync:** Fast local rules/profile live in `~/.gemini/rules/learned-rules.md` and `~/.gemini/learnings/preferences.md`; cross-agent semantic memories live in `second-brain`.
