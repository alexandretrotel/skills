---
name: clean-my-mac
description: Exhaustive macOS cleanup and health check. Audits memory pressure and swap, CPU hogs, battery health and sleep blockers, disk usage and APFS snapshots, system/app/browser caches, logs, developer tool caches (Xcode, simulators, npm/pnpm/yarn/bun, pip/uv, cargo, Go, Gradle, CocoaPods, Docker, AI models), stale node_modules and build artifacts, Homebrew, unused apps and leftovers, login items, launch agents and background processes, large and old files, and pending updates (recommending topgrade for machine-wide upgrades of Homebrew, App Store apps, global npm/pnpm/bun packages, cargo/rustup, mise and uv tools). It produces a prioritized report with reclaimable sizes and risk levels, then cleans only what the user approves. Use this whenever the user says "clean my mac", "clean up my mac/macbook/computer", "free up space", "my disk is full", "storage almost full", "my mac is slow", "fan always on", "battery drains fast", "what's eating my RAM/CPU", "remove junk", "declutter", "tune up", "optimize my mac", "what can I delete", "update everything on my mac", "update my global tools/package managers", or asks for anything like CleanMyMac. Use it even if they mention only one of those areas, because the whole picture usually explains the symptom.
---

# Clean My Mac

Act like a careful Mac technician: measure everything first, explain it in plain language with real numbers, recommend what's worth doing, and clean only what the owner agrees to. Avoid both failure modes: deleting something that can't be regenerated, and fussing over a 20 MB cache while 40 GB of simulators sit untouched.

## 1. Audit (read-only)

```bash
OUT=$(mktemp -t mac-audit); bash <skill-dir>/scripts/audit.sh > "$OUT" 2>&1; echo "$OUT"
```

- Takes 1–5 minutes: use a long timeout or run it in the background, then read the whole file. Don't run two audits at once; parallel scans distort CPU readings.
- Always run all sections, even for a single complaint: a slow Mac is often a full disk plus swap. Sections can be run alone (`system memory cpu battery disk caches dev projects brew apps startup files maintenance`); the fast ones finish in ~10 s if you want to report early.
- `DENIED` means macOS privacy protection blocked the read. Report it, and say Full Disk Access for the terminal app (System Settings → Privacy & Security) unlocks it.
- Dig deeper with your own read-only commands when something looks odd (`du -sh`, `ps -p <pid> -o command=`, `launchctl print gui/$(id -u)/<label>`).

## 2. Interpret

- **Memory:** free < 20 % or swap > ~25 % of RAM is real pressure. High "used" RAM alone is normal. Name the apps (helpers summed). Uptime > 14 days with swap: a restart is the cheapest fix. Never suggest `sudo purge` or RAM cleaners.
- **CPU:** name processes sustaining > 30 % or with hours of CPU time. Explain system ones instead of killing them: `kernel_task` = thermal throttling (find the heat source), `mds*`/`mdworker` = Spotlight indexing, `photoanalysisd` = Photos after imports, `bird`/`cloudd` = iCloud sync, `WindowServer` = displays/transparency.
- **Battery:** max capacity < 80 % or condition ≠ Normal is hardware wear. Report cycle count, sleep-assertion holders and top energy users.
- **Disk:** use `/System/Volumes/Data`. < 15 % or < 20 GB free is urgent. Purgeable space and local Time Machine snapshots are managed by macOS; list them separately (never delete `com.apple.os.update-*` snapshots).
- **Project artifacts:** `node_modules`, `target/`, `.venv`… are 🟢 only when the project is older than ~30 days; active projects are 🟡.
- **Apps:** "never used" can mean Spotlight has no data (CLI-launched, menu-bar, VPN, drivers). Skip Apple apps.
- **Launch agents:** status ≠ 0 with PID `-` is a crashing job. Agents of uninstalled apps are safe to boot out. Unknown vendors or odd paths: show the plist (`plutil -p`) and let the user decide.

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

- **Use the tool's own cleanup**, not `rm`: `brew cleanup --prune=all`, `brew autoremove`, `pnpm store prune`, `npm cache clean --force`, `uv cache prune`, `xcrun simctl delete unavailable`, `docker system prune`, `go clean -modcache`… `docker system prune -a --volumes` is 🔴: it deletes volumes (databases).
- **Trash user files** instead of `rm` (`osascript -e 'tell application "Finder" to delete POSIX file "/path"'`). `rm -rf` is for caches and build artifacts only.
- **Quit the app first** before clearing its cache. In browser profiles, delete only `Cache`, `Code Cache`, `GPUCache`, `Service Worker`; never `Cookies`, `Login Data`, `History`, `Local Storage`, `IndexedDB`.
- **Uninstall:** `brew uninstall --cask --zap` for casks, otherwise the vendor uninstaller or Trash, then offer the leftovers (Application Support, Caches, Preferences, Containers, LaunchAgents for the bundle id) with sizes. A leftover Application Support folder can hold user data: ask.
- **Agents/login items:** disable rather than delete (`launchctl bootout gui/$(id -u)/<label>`, then Trash the plist), or point to System Settings → General → Login Items. Never touch `com.apple.*`.
- **sudo:** never silently; say which command and why.
- One cleanup at a time; check each result, report failures and carry on.

## 5. Verify and summarize

Re-measure (`df -h /System/Volumes/Data`, `du -sh` on cleaned paths). End with a before → after table, what was skipped, and what's left for the user (Full Disk Access, sudo, settings). For outdated global tools, recommend `brew install topgrade`, then `topgrade --dry-run`, then `topgrade` rather than upgrading each manager by hand; it respects the managers' own release-age settings. Project dependencies belong to the update-dependencies skill. Suggest one or two habits that stop the problem returning.

## Never touch

Unless the user names the specific item: Photos library, Messages, Mail, iCloud Drive/`CloudStorage`, Keychains, containers of installed apps, iOS and Time Machine backups, `/System`, `com.apple.*` agents, language files inside apps (breaks signatures), and any project content that isn't a regenerable artifact. Never disable SIP, Gatekeeper, FileVault or Spotlight as a "speed-up". If there's no Time Machine destination, say so before recommending any 🔴 deletion.

## Next

Project dependencies belong to `update-dependencies`, and stale local branches and worktrees to `clean-git`. If you're not sure what to run, use `pick-skill`.
