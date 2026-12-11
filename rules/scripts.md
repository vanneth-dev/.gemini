# Script Creation Rules

When creating standalone scripts, CLI utilities, or automation tools (unless the project already mandates another runtime or the user explicitly requests one):

1. **Shell (`.sh`) — default for simple automation & glue**
   - Use for file ops, git/build wrappers, DevOps glue, and quick OS tasks.
   - Start with `#!/usr/bin/env bash` and `set -euo pipefail`.
   - Quote variables (`"$var"`), validate required args/tools, and `chmod +x` the script.

2. **Go (`.go`) — default for structured or non-trivial scripts**
   - Use when a script needs structured CLI flags, JSON/HTTP/API calls, concurrency, complex logic, or cross-platform reliability beyond clean shell.
   - Prefer the Go standard library; avoid unnecessary third-party dependencies.
   - Keep it runnable with `go run` or buildable as a single static binary; format with `gofmt` and check with `go vet`.

3. **Rust (`.rs` / Cargo) — when low-level access or peak performance is needed**
   - Use for low-level OS/hardware/syscall/FFI access, memory/CPU-critical tooling, binary parsing, or zero-overhead native utilities.
   - Handle errors explicitly (`Result`, avoid `.unwrap()` in production paths); verify with `cargo check` / `cargo clippy`.

- Do not default to Python or Node.js for standalone scripts unless the existing repo requires it or the user asks for it.
