---
name: clean-my-mac
description: Exhaustive macOS cleanup and health check. Audits memory pressure and swap, CPU hogs, battery health and sleep blockers, disk usage and APFS snapshots, system/app/browser caches, logs, developer tool caches (Xcode, simulators, npm/pnpm/yarn/bun, pip/uv, cargo, Go, Gradle, CocoaPods, Docker, AI models), stale node_modules and build artifacts, Homebrew, unused apps and leftovers, login items, launch agents and background processes, large and old files, and pending updates (recommending topgrade for machine-wide upgrades of Homebrew, App Store apps, global npm/pnpm/bun packages, cargo/rustup, mise and uv tools). It produces a prioritized report with reclaimable sizes and risk levels, then cleans only what the user approves. Use this whenever the user says "clean my mac", "clean up my mac/macbook/computer", "free up space", "my disk is full", "storage almost full", "my mac is slow", "fan always on", "battery drains fast", "what's eating my RAM/CPU", "remove junk", "declutter", "tune up", "optimize my mac", "what can I delete", "update everything on my mac", "update my global tools/package managers", or asks for anything like CleanMyMac. Use it even if they mention only one of those areas, because the whole picture usually explains the symptom.
---

# Clean My Mac

The goal is to do what a careful, expert Mac technician would do. They look at everything first, then explain what they found in plain language with real numbers, recommend what is worth doing, and clean only what the owner agrees to. Two things go wrong with naive cleanup. One is deleting something that cannot be regenerated (photos, messages, app data, keychains). The other is spending effort on things that don't matter (clearing a 20 MB cache while 40 GB of simulators sit untouched). This skill guards against both.

## Workflow

### 1. Audit (read-only, always first)

Run the bundled audit script. It only reads: it never deletes, kills, unloads or updates anything.

```bash
OUT=$(mktemp -t clean-my-mac-audit); bash <skill-dir>/scripts/audit.sh > "$OUT" 2>&1; echo "$OUT"; wc -l "$OUT"
```

- Write to a fresh `mktemp` file every time. A fixed path gets clobbered if another audit runs at the same time, and the output comes back interleaved and wrong.
- A full run takes about 1–5 minutes, mostly disk measurement. Use a long timeout (≥ 600000 ms) or run it in the background. Then read the whole output file.
- Don't run two audits at once. Parallel `du`/`find` scans fight for disk I/O and inflate the CPU readings, including `kernel_task`, so the numbers you report get distorted.
- Sections can be run alone or together: `system memory cpu battery disk caches dev projects brew apps startup processes files maintenance`. If the user only asked about one thing ("why is my fan loud"), still run everything: a slow Mac is often a full disk plus swap, and a draining battery is often a background process. The fast sections (`system memory cpu battery processes startup`) finish in about 10 s, so you can start with those and report early while the rest runs.
- `DENIED` means macOS privacy protection (TCC) blocked the read, usually for Mail, Messages, Safari, Photos, Trash and some containers. Say so in the report. Tell the user they can grant Full Disk Access to their terminal app or Claude in System Settings → Privacy & Security → Full Disk Access if they want those measured. Don't try to work around it.
- Feel free to dig deeper with your own read-only commands when something looks interesting, for example `du -sh` on a surprising folder, `ps -p <pid> -o command=` to see what a process is, or `launchctl print gui/$(id -u)/<label>` for an unknown agent. The script is a starting point, not a cage.

### 2. Analyze

Read `references/playbook.md` before writing the report. It explains, for each finding type, what it is, whether it regenerates, the right cleanup command and the risk tier. Interpret the numbers rather than pasting them. Thresholds that matter:

- **Memory:** "free percentage" < 20 % or swap used > ~25 % of RAM means real memory pressure. High "used" RAM alone is normal, because macOS caches aggressively. Name the apps (grouped helpers) actually responsible.
- **CPU:** a process sustaining > 30 % in the sample, or with hours of accumulated CPU time, is worth naming. Load average far above the core count means the machine is saturated. Explain normal system processes (`WindowServer`, `kernel_task` as thermal throttle, `mds_stores`/`mdworker` while Spotlight indexes, `photoanalysisd`/`mediaanalysisd` after imports) rather than suggesting the user kill them.
- **Battery:** maximum capacity < 80 % or condition ≠ Normal means degraded. Report cycle count. Name the processes holding sleep assertions and the top energy users.
- **Disk:** < 15 % free or < 20 GB free is urgent; macOS needs headroom for swap, updates and snapshots. Note purgeable space and local snapshots separately, because they are reclaimable but managed by macOS.

### 3. Report

Lead with what matters most to *this* user's complaint. Use this structure:

```
# Mac cleanup report — <model>, macOS <ver>, <date>

## Health at a glance
| Area | Status | Detail |   ← memory, CPU, battery, disk, startup, updates: 🟢/🟡/🔴 + one-line reason

## Biggest wins
3–5 bullets, each one sentence with the number: "Delete pnpm store orphans: ~8 GB, zero risk."

## Reclaimable space
| # | What | Size | Risk | How |   ← sorted by size; every row has an exact command or exact UI path

## Performance & battery
What is actually using RAM/CPU/energy, what keeps the Mac awake, which login items and
background agents run, and which ones look unnecessary or broken.

## Apps
Unused 90+ days (with last-used date and size), leftovers of uninstalled apps, outdated apps.

## Not measured
DENIED paths and anything skipped, and how to unlock them.

## Proposed plan
Numbered actions grouped by risk tier:
  🟢 Safe — regenerates automatically, no data loss (caches, logs, build artifacts of inactive projects, brew cleanup)
  🟡 Review — your call (unused apps, old downloads, login items, old runtime versions, simulators)
  🔴 Careful — irreversible personal data, or needs admin (iOS backups, large personal files, sudo commands)
Ask: "Which numbers should I run?" (accept "all safe", "1-5, 8", etc.)
```

Sizes come from the audit, never estimates. If you haven't measured something, say so. Skip rows under ~50 MB unless they matter for another reason (a crashing agent, a failing launch job). Hundreds of tiny rows bury the wins.

### 4. Clean (only what the user approved)

Act only on items the user explicitly selected in this conversation. A general "go ahead and clean" after seeing the report covers 🟢 items only. 🟡 and 🔴 items each need a clear yes. Then:

- **Prefer the tool's own cleanup command** over `rm`, because tools know which parts are safe and keep their indexes consistent: `brew cleanup --prune=all`, `brew autoremove`, `pnpm store prune`, `npm cache clean --force`, `yarn cache clean`, `uv cache clean`, `pip cache purge`, `xcrun simctl delete unavailable`, `docker system prune`, `go clean -modcache`, `cargo cache` and so on. See the playbook.
- **Move user-owned files to the Trash, don't `rm` them**, so the user can still undo: `osascript -e 'tell application "Finder" to delete POSIX file "/path"'`. Reserve `rm -rf` for pure caches and build artifacts that regenerate.
- **Quit the owning app first** before clearing its cache (`osascript -e 'quit app "Slack"'`). Clearing caches under a running app can corrupt state or be undone immediately.
- **Uninstall apps properly:** `brew uninstall --cask --zap <cask>` if Homebrew installed it, otherwise move the `.app` to Trash, then offer to trash its leftovers (`~/Library/Application Support/<name>`, `Caches/<bundle-id>`, `Preferences/<bundle-id>.plist`, `Containers/<bundle-id>`, `Saved Application State/<bundle-id>.savedState`, `LaunchAgents/<bundle-id>*.plist`). Show the leftover list and sizes before trashing.
- **Login items and agents:** disable rather than delete. For user agents use `launchctl bootout gui/$(id -u)/<label>`, then move the plist to Trash. For app-registered items, point the user to System Settings → General → Login Items & Extensions. Never touch `com.apple.*`.
- **sudo:** never run it silently. Tell the user which command needs admin and why. Let them run it or approve it.
- **Processes:** quitting an app (`osascript -e 'quit app "X"'`) is gentler than `kill`. Only `kill` with the user's OK and never system processes. Don't run `sudo purge` as a "RAM cleaner"; it just evicts useful cache. Explain that instead.
- Run independent cleanups one at a time and check each result. If one fails, report it and carry on with the others.

### 5. Verify and summarize

Re-measure what you touched (`df -h /System/Volumes/Data`, `du -sh` on the cleaned paths, `memory_pressure` if you quit apps). Finish with a short before → after table: free disk space, items done, items skipped, and anything left for the user to do by hand (Full Disk Access, sudo commands, System Settings toggles). If the audit showed outdated global tools (brew outdated, `mas`, global packages), recommend running `topgrade` (after `topgrade --dry-run`) rather than upgrading each manager by hand. See the playbook §12. Mention the one or two habits that would stop the problem returning, for example `brew cleanup` running automatically (`HOMEBREW_CLEANUP_PERIODIC_FULL_DAYS`), `pnpm store prune` monthly, or deleting simulators for old iOS versions.

## Never touch

Not without the user naming the specific item: the Photos library, Messages and attachments, Mail data, iCloud Drive / `Mobile Documents` / `CloudStorage`, Keychains, `~/Library/Containers` and `Group Containers` of *installed* apps, iOS device backups, Time Machine backups, anything under `/System` or SIP-protected paths, `com.apple.*` launch agents/daemons, language files inside apps (breaks code signatures), and any project folder that isn't a regenerable artifact (`.git`, source, `.env`). Don't disable SIP, Gatekeeper, FileVault or Spotlight as a "speed-up".
