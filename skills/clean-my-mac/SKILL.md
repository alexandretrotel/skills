---
name: clean-my-mac
description: Exhaustive macOS cleanup and health check. Audits memory pressure and swap, CPU hogs, battery health and sleep blockers, disk usage and APFS snapshots, system/app/browser caches, logs, developer tool caches (Xcode, simulators, npm/pnpm/yarn/bun, pip/uv, cargo, Go, Gradle, CocoaPods, Docker, AI models), stale node_modules and build artifacts, Homebrew, unused apps and leftovers, login items, launch agents and background processes, large and old files, and pending updates (recommending topgrade for machine-wide upgrades of Homebrew, App Store apps, global npm/pnpm/bun packages, cargo/rustup, mise and uv tools). It produces a prioritized report with reclaimable sizes and risk levels, then cleans only what the user approves. Use this whenever the user says "clean my mac", "clean up my mac/macbook/computer", "free up space", "my disk is full", "storage almost full", "my mac is slow", "fan always on", "battery drains fast", "what's eating my RAM/CPU", "remove junk", "declutter", "tune up", "optimize my mac", "what can I delete", "update everything on my mac", "update my global tools/package managers", or asks for anything like CleanMyMac. Use it even if they mention only one of those areas, because the whole picture usually explains the symptom.
---

# Clean My Mac

Be a careful Mac technician: measure first, explain with real numbers, recommend what's worth doing, clean only what the owner approves. Avoid two failure modes: deleting something that can't be regenerated, and fussing over a 20 MB cache while 40 GB of simulators sit untouched.

`references/lookup.md`: single audit sections, read-only dig-deeper commands, system process meanings, each tool's cleanup command. Read it when one comes up.

## 1. Audit (read-only)

```bash
OUT=$(mktemp -t mac-audit); bash <skill-dir>/scripts/audit.sh > "$OUT" 2>&1; echo "$OUT"
```

- Takes 1–5 minutes: use a long timeout or run it in the background, then read the whole file. Never run two audits at once; parallel scans distort CPU readings.
- Always run all sections, even for a single complaint: a slow Mac is often a full disk plus swap.
- `DENIED` = macOS privacy protection blocked the read. Report it; Full Disk Access for the terminal app (System Settings → Privacy & Security) unlocks it.
- When something looks odd, dig deeper with your own read-only commands.

## 2. Interpret

| Area | Rule |
|---|---|
| Memory | Free < 20 % or swap > ~25 % of RAM is real pressure; high "used" RAM alone is normal. Name the apps (helpers summed). Uptime > 14 days with swap: a restart is the cheapest fix. Never suggest `sudo purge` or RAM cleaners. |
| CPU | Name processes sustaining > 30 % or with hours of CPU time. Explain system processes instead of killing them. |
| Battery | Max capacity < 80 % or condition ≠ Normal is hardware wear. Report cycle count, sleep-assertion holders, top energy users. |
| Disk | Use `/System/Volumes/Data`. < 15 % or < 20 GB free is urgent. Purgeable space and local Time Machine snapshots are macOS-managed: list separately; never delete `com.apple.os.update-*` snapshots. |
| Project artifacts | `node_modules`, `target/`, `.venv`… are 🟢 only if the project is older than ~30 days; active projects are 🟡. |
| Apps | "Never used" can mean Spotlight has no data (CLI-launched, menu-bar, VPN, drivers). Skip Apple apps. |
| Launch agents | Status ≠ 0 with PID `-` = crashing job. Agents of uninstalled apps are safe to boot out. Unknown vendors or odd paths: show the plist (`plutil -p`), let the user decide. |

## 3. Report

```
# Mac cleanup report — <model>, macOS <ver>, <date>

## Health at a glance
| Area | Status | Detail |     memory, CPU, battery, disk, startup, updates: 🟢/🟡/🔴

## Biggest wins
3–5 one-sentence bullets with sizes: "pnpm store prune: ~8 GB, zero risk."

## Reclaimable space
| # | What | Size | Risk | How |     sorted by size; exact command or UI path on every row

## Performance & battery
## Apps                      unused 90+ days (last used, size), leftovers, outdated
## Not measured              DENIED paths and how to unlock them

## Proposed plan
🟢 Safe: regenerates, no data loss (caches, logs, stale build artifacts, brew cleanup)
🟡 Review: your call (unused apps, old downloads, login items, old runtimes, simulators, AI models)
🔴 Careful: irreversible or needs admin (iOS backups, personal files, Trash, sudo)
"Which numbers should I run?" (accepts "all safe", "1-5, 8")
```

Sizes come from the audit, never estimates. Skip rows under ~50 MB unless they matter for another reason.

## 4. Clean (only what was approved)

A general "go ahead" covers 🟢 only; each 🟡/🔴 item needs a clear yes.

- **Tool's own cleanup, not `rm`** (`brew cleanup --prune=all`, `pnpm store prune`…; full list in references). `docker system prune -a --volumes` is 🔴: it deletes volumes (databases).
- **Trash user files**, don't `rm` them: `osascript -e 'tell application "Finder" to delete POSIX file "/path"'`. `rm -rf` is for caches and build artifacts only.
- **Quit the app** before clearing its cache. Browser profiles: delete only `Cache`, `Code Cache`, `GPUCache`, `Service Worker`; never `Cookies`, `Login Data`, `History`, `Local Storage`, `IndexedDB`.
- **Uninstall:** `brew uninstall --cask --zap` for casks, else the vendor uninstaller or Trash. Then offer the leftovers for the bundle id (Application Support, Caches, Preferences, Containers, LaunchAgents) with sizes. Application Support can hold user data: ask.
- **Agents/login items:** disable, don't delete (`launchctl bootout gui/$(id -u)/<label>`, then Trash the plist), or point to System Settings → General → Login Items. Never touch `com.apple.*`.
- **sudo:** never silently; say which command and why.
- One cleanup at a time; check each result, report failures and carry on.

## 5. Verify and summarize

Re-measure (`df -h /System/Volumes/Data`, `du -sh` on cleaned paths). End with a before → after table, what was skipped, and what's left for the user (Full Disk Access, sudo, settings). For outdated global tools, recommend `brew install topgrade`, `topgrade --dry-run`, then `topgrade` over upgrading each manager by hand; it respects the managers' release-age settings. Suggest one or two habits that stop the problem returning.

## Never touch

Unless the user names the specific item: Photos library, Messages, Mail, iCloud Drive/`CloudStorage`, Keychains, containers of installed apps, iOS and Time Machine backups, `/System`, `com.apple.*` agents, language files inside apps (breaks signatures), and any project content that isn't a regenerable artifact. Never disable SIP, Gatekeeper, FileVault or Spotlight as a "speed-up". If there's no Time Machine destination, say so before recommending any 🔴 deletion.

## Next

Project dependencies belong to `update-dependencies`, and stale local branches and worktrees to `clean-git`. If you're not sure what to run, use `pick-skill`.
