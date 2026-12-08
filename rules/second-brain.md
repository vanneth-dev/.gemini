## Cloud Second Brain Protocol

- **Only for non-trivial tasks**: Do NOT query `brain_search` for simple greetings, syntax lookups, or one-off questions.
- **Before starting non-trivial project/architecture/debugging tasks**: Call `brain_search` (it checks your local cache `~/.second-brain-cache/memories.json` first and only calls Supabase `pgvector` when needed).
- **When the user shares preferences, architecture decisions, or solves tricky bugs**: Save them with `brain_save` (using a concise `title`, appropriate `category` from `note|decision|preference|project|snippet|fact`, and `tags`).
- **Keep entries distilled**: Save clear, reusable facts/decisions—not raw logs, secrets, or passwords.
