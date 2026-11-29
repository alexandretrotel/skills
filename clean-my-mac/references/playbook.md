# Cleanup playbook

What each audit finding means, whether it comes back on its own, how to clean it, and the risk tier.
🟢 Safe: regenerates, no data loss. 🟡 Review: the user's judgment. 🔴 Careful: irreversible or admin.

## Contents
1. Memory & processes
2. CPU & thermals
3. Battery & sleep
4. Disk & snapshots
5. System, app & browser caches, logs
6. Developer tools
7. Project build artifacts
8. Homebrew
9. Applications & leftovers
10. Login items, launch agents, extensions
11. User files
12. Maintenance

---

## 1. Memory & processes

| Finding | Meaning | Action |
|---|---|---|
| free % ≥ 30, little swap | Healthy. High "used" RAM is normal, because macOS uses spare RAM as file cache. | Say so; nothing to do. |
| free % < 20, swap > 25 % of RAM, rising swapouts | Real pressure: the Mac is paging to SSD and feels sluggish. | Name the top grouped apps. 🟡 Quit the heaviest ones you don't need. Close tabs (each Chromium tab is a renderer process). Restart apps that leak, such as Electron apps with RSS growing over days. |
| Uptime > 14 days with swap in use | Leaks accumulate, and swap files and compressed memory only fully reset on reboot. | 🟢 Suggest a restart; it's the cheapest fix. |
| Zombie (`Z`) processes | Dead children whose parent hasn't reaped them. They use no RAM. | Usually ignore. If there are many, restart the parent app. |
| Duplicate helpers (e.g. 40× `SetStoreUpdateService`, 20× `Code Helper (Plugin)`) | Each extension/tab/workspace spawns helpers. | 🟡 Disable unused VS Code extensions; close stale windows. |

Don't recommend `sudo purge`, "RAM cleaner" apps, or killing `kernel_task`, `WindowServer`, `launchd` or `mds*`.

## 2. CPU & thermals

| Process | Meaning | Action |
|---|---|---|
| `kernel_task` high | Thermal throttling: macOS deliberately occupies the CPU to cool down. | Find the real heat source (other top processes, external display, charging + heavy load, blocked vents). |
| `WindowServer` high | Many displays, high refresh rate, transparency, many windows or animated wallpaper. | 🟡 Reduce transparency/motion in Accessibility, close windows, check for scaled displays. |
| `mds`, `mds_stores`, `mdworker_shared`, `corespotlightd` | Spotlight indexing. Normal after updates or large file changes. | Wait. If it's constant, exclude huge churny folders (`node_modules`, VM disks, build output) in System Settings → Spotlight → Search Privacy. |
| `photoanalysisd`, `mediaanalysisd` | Photos face/scene analysis. | Normal after imports and runs while plugged in. Let it finish. |
| `bird`, `cloudd`, `fileproviderd` | iCloud sync. | Check iCloud Drive status; a stuck upload can loop. |
| `backupd` | Time Machine. | Normal during backups. |
| `softwareupdated`, `XProtect*` | Updates and security scans. | Normal, temporary. |
| Third-party app sustained > 30 % in the background | Bug, runaway sync or a crypto/AI workload. | 🟡 Quit or restart it. If it recurs, update or report it. |
| Accumulated CPU time of hours on a non-system process | Chronic background consumer. | Name it, and suggest disabling its background agent or login item. |

## 3. Battery & sleep

- **Maximum capacity < 80 % or condition "Service Recommended":** hardware wear. Software can't fix it. Mention Apple battery service. Cycle counts above ~1000 are near end of life on Apple-silicon MacBooks.
- **Sleep assertions** (`PreventUserIdleSystemSleep`, `NoIdleSleepAssertion`): the named process keeps the Mac awake. Common culprits are Electron apps playing media, `coreaudiod` (an app holding the audio device open, e.g. Messages, Zoom, a browser tab with WebRTC), sync clients, Docker/VMs, and `caffeinate`. 🟡 Quit or reconfigure the owner.
- **Top energy users** (`top -o power`): the honest "what's draining my battery" list. Chromium browsers, Electron apps, video calls, Docker/VMs and Spotlight during indexing are typical.
- **Settings:** `powernap 1` plus `tcpkeepalive 1` mean small wakes during sleep. Low Power Mode helps on battery. Leave optimized charging enabled.
- Background-heavy login items (sync, VPN, launchers) cost battery even when idle.

## 4. Disk & snapshots

- Use **`/System/Volumes/Data`** for "used"; `/` is the sealed system volume and always looks small.
- **Purgeable:** space macOS will free on demand (iCloud-optimized files, caches, snapshots). It is not a problem, but Finder may count it as "used".
- **Local Time Machine snapshots** (`com.apple.TimeMachine.*`): macOS removes them automatically under pressure or after 24 h. If you urgently need space: 🟡 `tmutil thinlocalsnapshots / 999999999999 4`. Never delete the `com.apple.os.update-*` snapshots.
- Below ~10 % free, macOS slows down, updates fail and swap can't grow. Treat that as 🔴 urgent in the report.
- `~/Library/Application Support/com.apple.wallpaper` (dynamic/aerial wallpapers, often 0.5–5 GB): 🟡 deleting downloaded aerials in System Settings → Wallpaper reclaims it. Don't `rm`.

## 5. System, app & browser caches, logs

| Path | Regenerates? | How to clean | Tier |
|---|---|---|---|
| `~/Library/Caches/<app>` | Yes | Quit the app, then `rm -rf ~/Library/Caches/<app>/*`. Avoid wiping the whole Caches folder blindly while apps run. Skip `com.apple.*` system caches unless huge, and quit nothing system-level. | 🟢 |
| `~/Library/Logs`, `~/Library/Logs/DiagnosticReports` | Yes | `rm -rf ~/Library/Logs/DiagnosticReports/*`. Old app logs are fine to delete. | 🟢 |
| `/Library/Logs`, `/private/var/log`, `/Library/Caches` | Yes | Needs sudo. Usually small; macOS rotates them. Only bother if > 1 GB. | 🔴 (sudo) |
| Trash | n/a | `osascript -e 'tell application "Finder" to empty trash'`. Irreversible, so confirm. | 🔴 |
| Chrome/Brave/Edge/Arc/Helium `Service Worker`, `Code Cache`, `GPUCache` | Yes | Quit the browser, then delete those folders inside the profile. Never delete `Cookies`, `Login Data`, `History`, `Bookmarks`, `Local Storage` or `IndexedDB`, because those hold logins and data. | 🟢 |
| Safari cache (`com.apple.Safari`) | Yes | Safari → Settings → Advanced → "Show features for web developers", then Develop → Empty Caches. | 🟢 |
| Firefox cache (`~/Library/Caches/Firefox`) | Yes | Quit Firefox, then delete. | 🟢 |
| Spotify `PersistentCache` / `com.spotify.client` | Yes, re-downloads streamed audio | In-app: Settings → Storage → Clear cache. Offline downloads are separate; keep them. | 🟢 |
| Slack/Discord/Teams/Notion `Cache`, `Code Cache`, `Service Worker` | Yes | Quit the app, then delete those subfolders. | 🟢 |
| VS Code/Cursor `CachedData`, `Cache`, `logs` | Yes | Quit the editor, then delete. | 🟢 |
| VS Code/Cursor `User/workspaceStorage` | Per-workspace state (open tabs, some extension data) | 🟡 Delete subfolders for projects that no longer exist. | 🟡 |
| `~/.cache/*` | Generally yes | Inspect the subfolders; most are tool caches. | 🟢/🟡 |

## 6. Developer tools

Prefer each tool's own cleanup command. If the tool isn't installed but its folder remains, the folder is orphaned: 🟢 `rm -rf` it.

| Item | Command | Tier | Notes |
|---|---|---|---|
| Xcode DerivedData | `rm -rf ~/Library/Developer/Xcode/DerivedData/*` | 🟢 | Rebuilt on the next build (slower first build). |
| Xcode Archives | Review in Xcode → Organizer | 🟡 | Needed to symbolicate crash reports for shipped builds. Keep the latest per app. |
| iOS/watchOS DeviceSupport | `rm -rf "~/Library/Developer/Xcode/iOS DeviceSupport/<old versions>"` | 🟢 | Re-created when that device connects. Keep the version of the user's current device. |
| Unavailable simulators | `xcrun simctl delete unavailable` | 🟢 | |
| Simulator devices (all) | `xcrun simctl erase all` (resets) or delete specific ones | 🟡 | Loses app data inside simulators. |
| Simulator runtimes (`/Library/Developer/CoreSimulator/Volumes`, `Images`) | `xcrun simctl runtime list`, then `xcrun simctl runtime delete <id>` | 🟡 | Several GB each. Keep the runtimes the user targets. |
| CoreSimulator Caches | `rm -rf ~/Library/Developer/CoreSimulator/Caches/*` | 🟢 | |
| npm | `npm cache clean --force` | 🟢 | |
| pnpm store (`~/Library/pnpm/store`) | `pnpm store prune` | 🟢 | Removes packages not referenced by any project. Often frees most of it. |
| Yarn | `yarn cache clean` (v1) / `yarn cache clean --all` (berry) | 🟢 | |
| Bun | `bun pm cache rm` | 🟢 | |
| pip | `pip cache purge` | 🟢 | |
| uv | `uv cache prune` (keeps what's in use) or `uv cache clean` | 🟢 | |
| Poetry | `poetry cache clear --all .` | 🟢 | |
| Conda pkgs | `conda clean --all -y` | 🟢 | |
| Cargo registry/git | `cargo install cargo-cache && cargo cache -a`, or `rm -rf ~/.cargo/registry/cache ~/.cargo/git/checkouts` | 🟢 | Sources re-download on the next build. |
| rustup toolchains | `rustup toolchain list`, then `rustup toolchain uninstall <old>` | 🟡 | Keep stable plus whatever the projects pin. |
| Go | `go clean -modcache` and `go clean -cache` | 🟢 | |
| Gradle | `rm -rf ~/.gradle/caches/` (stop daemons first: `gradle --stop`) | 🟢 | |
| Maven | `rm -rf ~/.m2/repository` | 🟢 | Full re-download on the next build. |
| CocoaPods | `pod cache clean --all` | 🟢 | |
| SwiftPM | `rm -rf ~/Library/Caches/org.swift.swiftpm` | 🟢 | |
| Playwright/Puppeteer/Cypress browsers | `npx playwright uninstall --all` / delete the folder | 🟢 | Re-installed on demand. |
| node-gyp, TypeScript caches | Delete the folder. | 🟢 | |
| nvm/fnm/volta/mise/asdf/pyenv/rbenv old versions | e.g. `nvm uninstall <v>`, `mise prune`, `pyenv uninstall <v>` | 🟡 | Keep the versions the projects use (`.nvmrc`, `.tool-versions`, `mise.toml`). |
| mise cache (`~/Library/Caches/mise`) | `mise cache clear` | 🟢 | |
| Docker | `docker system df`, then `docker system prune` (stopped containers, dangling images, unused networks, build cache) | 🟢 | |
| Docker (aggressive) | `docker system prune -a --volumes` | 🔴 | Deletes all unused images and **volumes (databases!)**. |
| Docker Desktop VM disk (`com.docker.docker/Data/vms`) | Shrinks only via Docker Desktop → Troubleshoot → Clean/Purge data | 🔴 | Its size is the allocated disk, not live data. |
| OrbStack / Colima / Lima | `orb prune` / `colima prune` / `limactl prune` | 🟢 | |
| Android SDK, AVDs | Android Studio → SDK Manager / Device Manager | 🟡 | Old system images are 1–3 GB each. |
| Ollama / LM Studio models | `ollama rm <model>` / delete in LM Studio | 🟡 | Multi-GB each, and re-downloading is slow. List them with sizes. |
| Hugging Face cache | `huggingface-cli delete-cache` (interactive) or delete model folders | 🟡 | |
| VS Code/Cursor extensions | Old versions of the same extension are left over after updates. | 🟢 | Delete older duplicate version folders; uninstall unused extensions in the editor. |
| JetBrains caches/logs | `~/Library/Caches/JetBrains/<old IDE versions>`, `~/Library/Logs/JetBrains` | 🟢 | Old IDE version folders are fully orphaned after upgrades. |

## 7. Project build artifacts

`node_modules`, `.venv`/`venv`, Rust `target/`, `.next`, `.nuxt`, `.turbo`, `.parcel-cache`, `Pods`, `.dart_tool`, `.build`, `__pycache__`, `.gradle` inside projects.

- 🟢 for projects whose **age > 30 days** (not touched recently). Reinstalling is one command (`pnpm i`, `uv sync`, `cargo build`).
- 🟡 for active projects (age < 30 d). Deleting works, but costs the user a reinstall today. Usually skip them.
- Clean with `rm -rf <path>` or, across many: `npx npkill` (interactive) or `find ~/code -name node_modules -type d -prune -mtime +30 -exec rm -rf {} +`.
- Never delete the project folder itself, `.git`, or anything without a recognisable lockfile/manifest next to it.

## 8. Homebrew

| Action | Command | Tier |
|---|---|---|
| Remove old versions + download cache | `brew cleanup --prune=all` (also `-s` to scrub the cache of latest versions) | 🟢 |
| Remove orphaned dependencies | `brew autoremove` | 🟢 |
| Upgrade outdated | `brew upgrade` (casks: `brew upgrade --cask --greedy` for self-updating apps) | 🟡, can change behaviour |
| Unused leaves | Ask the user about each top-level formula they don't recognise; `brew uses --installed <f>` shows dependents. `brew uninstall <f>` then `brew autoremove`. | 🟡 |
| `brew doctor` warnings | Fix unlinked kegs (`brew link <f>` or uninstall), deprecated/disabled formulae (find a replacement), stray files | 🟡 |
| Services left running | `brew services list`, then `brew services stop <name>` for unused ones (postgres, redis, mysql running for no reason) | 🟡 |
| Make it automatic | `export HOMEBREW_CLEANUP_PERIODIC_FULL_DAYS=7` (already the default: 30) | info |

## 9. Applications & leftovers

- **Unused apps:** 90+ days since last use, or "never" (beware: "never" can mean Spotlight has no data, e.g. CLI-launched apps). Show size and last-used date and let the user choose. Skip Apple apps and helpers the user may not launch directly (VPN agents, menu-bar utilities, drivers, security tools).
- **Uninstall:** Homebrew casks → `brew uninstall --cask --zap <cask>`. App Store → move to Trash (or Launchpad). Others → check for a vendor uninstaller first (Adobe, Microsoft, VPNs, antivirus, drivers ship them because they install system extensions or daemons), otherwise move the `.app` to Trash.
- **Leftovers** for a bundle id `X` (e.g. `com.vendor.App`) and name `N`:
  `~/Library/Application Support/N`, `~/Library/Caches/X`, `~/Library/Preferences/X.plist`, `~/Library/Containers/X`, `~/Library/Group Containers/*X*`, `~/Library/Saved Application State/X.savedState`, `~/Library/HTTPStorages/X`, `~/Library/WebKit/X`, `~/Library/Logs/N`, `~/Library/LaunchAgents/X*.plist`, `/Library/LaunchDaemons/X*.plist` (sudo), `/Library/PrivilegedHelperTools/X*` (sudo), `/Library/Application Support/N` (sudo).
  🟡 Trash them only after confirming the app is really gone. A leftover `Application Support` folder can contain user data (documents, databases), so ask.
- **Duplicates:** two versions of the same app (e.g. `Xcode.app` and `Xcode-beta.app`, each 10+ GB).
- **Updates:** `softwareupdate --list`, `mas outdated`, `brew outdated --cask --greedy`. Outdated apps are a security issue, not just clutter.

## 10. Login items, launch agents, extensions

- **Login items** (open at login): every one costs boot time, RAM and often battery. 🟡 Suggest removing the ones the user doesn't need at login. Path: System Settings → General → Login Items & Extensions.
- **sfltool dumpbtm `[enabled, disallowed]`**: registered but blocked by the user. Harmless. If the app is gone, it's a stale entry that `sfltool resetbtm` clears (🔴 it resets *all* approvals, so the user re-approves everything; mention it only if the list is a mess).
- **LaunchAgents/LaunchDaemons plists:** map each to its app. Flags worth raising:
  - The plist belongs to an app that is no longer installed. 🟢 `launchctl bootout gui/$(id -u)/<label>` (daemons: `sudo launchctl bootout system/<label>`), then move the plist to Trash.
  - Updaters (`com.google.keystone`, `com.microsoft.update`, `com.adobe.*`): 🟡 keeping them up to date is useful, but they run constantly.
  - `launchctl list` status column ≠ 0 with PID `-`: the job is crashing or failing repeatedly. Investigate with `launchctl print gui/$(id -u)/<label>`.
  - Unknown vendor or odd path (`/tmp`, `~/.something`, a random name): flag it as possibly unwanted software, show the plist contents (`plutil -p`), and let the user decide.
- **System/kernel extensions:** list the third-party ones. Leftover VPN/antivirus/driver extensions from uninstalled apps can cause battery drain and kernel panics. Removal goes through the vendor uninstaller or System Settings → General → Login Items & Extensions → Extensions.
- **Privileged helper tools** (`/Library/PrivilegedHelperTools`): orphaned ones from uninstalled apps. 🔴 sudo removal along with their LaunchDaemon plist.

## 11. User files

All 🟡/🔴. The skill shows the information; the user decides.

- **Downloads:** installers (`.dmg/.pkg/.xip/.iso`) for apps already installed are 🟢-ish (still Trash, not rm). Files untouched for 180+ days: list the biggest.
- **Large files > 1 GB:** VM disks, videos, archives, old exports. List with date and let the user pick.
- **iOS backups** (`MobileSync/Backup`): often 10–100 GB. 🔴 Manage in Finder → device → Manage Backups. Never `rm` without the user confirming the specific backup and that a newer/iCloud backup exists.
- **Messages attachments:** System Settings → General → Storage → Messages, or set "Keep messages: 1 year". 🔴
- **Mail downloads** (`Mail Downloads`): 🟢 copies of opened attachments.
- **Photos library:** never touch. Suggest "Optimize Mac Storage" with iCloud Photos if it's large.
- **Music/GarageBand/Logic sound libraries** (`/Library/Application Support/GarageBand`, `Logic`, `Apple Loops`): several GB. 🟡 Remove via the app's Sound Library menu if unused.
- **Screenshots/recordings on the Desktop:** count and size. Suggest moving them out of the way and changing the save location (⌘⇧5 → Options).
- **Duplicates:** if the user asks, `fdupes -r` / `czkawka` via brew. Don't auto-delete.
- **macOS Storage settings** (System Settings → General → Storage) also offer "Empty Trash automatically", "Store in iCloud" and "Optimize Storage". Mention them as one-time toggles.

## 12. Maintenance

- **Pending macOS updates:** recommend installing them (security plus fixes for known leaks and battery bugs).
- **Global tools & package managers:** recommend [topgrade](https://github.com/topgrade-rs/topgrade) for machine-wide updates. It's one command that runs each installed manager's own upgrade: Homebrew formulae and casks, `mas`, npm/pnpm/bun/yarn globals, `cargo install`ed tools, rustup, mise, uv tools, pipx, gem, VS Code extensions, macOS updates, and more. Because it calls the managers themselves, their user-level release-age settings (`~/.npmrc` `min-release-age`, pnpm `minimumReleaseAge`, `~/.bunfig.toml`) still apply. Don't add flags that bypass them.
  - Not installed: 🟢 `brew install topgrade`.
  - Preview first: `topgrade --dry-run` lists the steps without running them.
  - Run: 🟡 `topgrade` (it asks before each step unless `-y`). `--disable system` skips macOS updates, which need sudo and a restart, so the user can do those separately. `--only <step>` / `--disable <step>` narrow it; `topgrade --edit-config` makes the choice permanent (`~/.config/topgrade.toml`).
  - `topgrade --cleanup` also runs each manager's cleanup (`brew cleanup`, old rustup toolchains…), which overlaps with §8 and the dev-cache section, so count it once in the report.
  - Project dependencies (a repo's lockfile, `packageManager` pin) aren't topgrade's job. Those go through the update-dependencies skill, one project at a time.
- **Time Machine:** if there's no destination, note there's no backup *before* recommending any 🔴 deletion.
- **FileVault/SIP/Gatekeeper:** report the status only. Never suggest disabling them.
- **Reboot:** after long uptime with swap pressure or misbehaving system daemons, a restart is the single most effective "cleanup".
