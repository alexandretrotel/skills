# Clean My Mac: lookup

Read when a matching item shows up in the audit or the cleanup plan.

## Audit sections

Run one alone with `bash <skill-dir>/scripts/audit.sh <section>`: `system memory cpu battery disk caches dev projects brew apps startup files maintenance`. The fast ones finish in ~10 s, useful to report early.

Read-only commands for digging deeper: `du -sh <path>`, `ps -p <pid> -o command=`, `launchctl print gui/$(id -u)/<label>`, `plutil -p <plist>`.

## System processes that look like hogs

Explain these instead of killing them:

| Process | Meaning |
|---|---|
| `kernel_task` | thermal throttling: find the heat source |
| `mds*`, `mdworker` | Spotlight indexing |
| `photoanalysisd` | Photos analysis after imports |
| `bird`, `cloudd` | iCloud sync |
| `WindowServer` | displays, transparency |

## Tool-native cleanup commands

Use these rather than `rm`:

- Homebrew: `brew cleanup --prune=all`, `brew autoremove`
- pnpm: `pnpm store prune` · npm: `npm cache clean --force` · uv: `uv cache prune`
- Simulators: `xcrun simctl delete unavailable`
- Go: `go clean -modcache`
- Docker: `docker system prune`. `docker system prune -a --volumes` is 🔴: it deletes volumes (databases).
