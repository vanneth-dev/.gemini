# Self-Learning & Learned Rules (Antigravity App & CLI)

## Self-Learning Protocol
- **Store:** `~/.gemini/learnings/LEARNINGS.md` (event log) and `~/.gemini/learnings/preferences.md` (UI/UX taste, code style, architecture & standards profile).
- **Before non-trivial UI, coding, or architecture tasks:** Read the relevant section of `~/.gemini/learnings/preferences.md` and grep `~/.gemini/learnings/LEARNINGS.md` for task keywords.
- **While working:** When the user corrects you, states a standing preference, confirms a UI/UX or code pattern they like, or when a fix resolves a non-obvious failure — update `~/.gemini/learnings/LEARNINGS.md` (and `~/.gemini/learnings/preferences.md` if it's a UI/UX, code style, or standard preference) immediately, and confirm in one short line.
- **Learn how the owner works:** also capture workflow habits (prompt style, when they want action vs. a plan, approval patterns, git/deploy habits, what frustrates them) into `~/.gemini/learnings/preferences.md` §4 or `~/.gemini/rules/my-rules.md`. Update in place, never duplicate.
- **Promote:** When a rule is stated as standing, costly to miss, or reaches `Seen: 2`, add a 1-line rule below (keep this section <= 30 lines; merge/demote if it grows).

## Learned Rules
- Never run third-party global installers or install new packages without vetting first and asking approval.
- Do not use Playwright/browser automation or screenshots unless explicitly requested in that message (report `not verified in browser` instead; applies to subagents too).
- Never modify permission allow rules automatically; leave permission widening to the user.
- After global `npm install -g`, verify the binary runs — npm on this machine skips native install scripts unless `--allow-scripts` is passed.
- For standalone scripts/CLI tools, default to Shell (`.sh`) for simple automation, Go (`.go`) for structured/non-trivial scripts, and Rust when low-level access or peak performance is needed (avoid defaulting to Python/Node unless required).
