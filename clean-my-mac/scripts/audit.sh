#!/bin/bash
# clean-my-mac audit — READ-ONLY. Collects everything worth cleaning on a Mac.
# Nothing here deletes, kills, unloads, updates or writes outside $TMPDIR.
#
# Usage: audit.sh [section ...]
# Sections: system memory cpu battery disk caches dev projects brew apps
#           startup processes files maintenance   (default: all)
#
# Sizes are printed as "<human>\t<path>" sorted largest first.
# "DENIED" means macOS privacy protection (Full Disk Access) blocked the read.

set -u
export HOMEBREW_NO_AUTO_UPDATE=1 HOMEBREW_NO_INSTALL_CLEANUP=1 HOMEBREW_NO_ENV_HINTS=1
export LC_ALL=C

# ---------- helpers ----------
# run a command with a hard timeout (macOS has no `timeout` by default)
tmo() { local t=$1; shift; perl -e 'alarm shift; exec @ARGV' "$t" "$@"; }

human() {
  awk -v k="$1" 'BEGIN{
    if (k>=1048576) printf "%.1fG", k/1048576;
    else if (k>=1024) printf "%.0fM", k/1024;
    else printf "%dK", k }'
}

# kb_of PATH -> prints KB (or nothing); returns 2 if permission denied
kb_of() {
  local out err
  err=$(mktemp)
  out=$(tmo "${DU_TIMEOUT:-90}" du -skx "$1" 2>"$err" | awk '{print $1}')
  if [ -z "$out" ] && grep -q "Operation not permitted\|Permission denied" "$err"; then
    rm -f "$err"; return 2
  fi
  rm -f "$err"
  [ -n "$out" ] && echo "$out"
}

# sizes PATH... -> sorted "human<TAB>path" lines for existing paths >= MIN_KB.
# Shows at most TOP lines (default: all). Paths blocked by privacy protection are
# summarised on one trailing "DENIED" line instead of being listed individually.
sizes() {
  local min=${MIN_KB:-1024} p kb rc tmp den
  tmp=$(mktemp); den=$(mktemp)
  for p in "$@"; do
    [ -e "$p" ] || continue
    kb=$(kb_of "$p"); rc=$?
    if [ $rc -eq 2 ]; then basename "$p" >>"$den"; continue; fi
    [ -n "$kb" ] && [ "$kb" -ge "$min" ] && printf "%s\t%s\n" "$kb" "$p" >>"$tmp"
  done
  sort -rn "$tmp" | head -n "${TOP:-100000}" | while IFS=$'\t' read -r kb rest; do
    printf "%s\t%s\n" "$(human "$kb")" "$rest"
  done
  if [ -s "$den" ]; then
    printf "DENIED (needs Full Disk Access, size unknown): %s\n" "$(tr '\n' ',' <"$den" | sed 's/,$//; s/,/, /g')"
  fi
  rm -f "$tmp" "$den"
}

# children DIR [N] -> top N children of DIR by size
children() {
  local d=$1 n=${2:-15}
  [ -d "$d" ] || return 0
  local list=()
  while IFS= read -r -d '' f; do list+=("$f"); done < <(find "$d" -mindepth 1 -maxdepth 1 -print0 2>/dev/null)
  [ ${#list[@]} -eq 0 ] && return 0
  TOP=$n sizes "${list[@]}"
}

total() { local kb; kb=$(kb_of "$1"); [ -n "${kb:-}" ] && printf "%s\t%s\n" "$(human "$kb")" "$1"; }

hdr() { printf "\n## %s\n" "$1"; }
sub() { printf "\n### %s\n" "$1"; }
have() { command -v "$1" >/dev/null 2>&1; }

H=$HOME

# ---------- sections ----------
s_system() {
  hdr "SYSTEM"
  sw_vers 2>/dev/null
  echo "Model: $(sysctl -n hw.model 2>/dev/null)  Chip: $(sysctl -n machdep.cpu.brand_string 2>/dev/null)"
  echo "RAM: $(( $(sysctl -n hw.memsize) / 1073741824 )) GB  Cores: $(sysctl -n hw.ncpu)"
  echo "Uptime: $(uptime | sed 's/^ *//')"
  echo "Last boot: $(sysctl -n kern.boottime | sed 's/.*} //')"
}

s_memory() {
  hdr "MEMORY"
  memory_pressure 2>/dev/null | grep -E "free percentage|Pages free|Pages active|Pages inactive|Pages wired|compressor|Swapins|Swapouts" | sed 's/^ *//'
  echo "Swap: $(sysctl -n vm.swapusage)"
  sub "Top 20 processes by memory (RSS MB)"
  ps -Ao pid=,rss=,comm= -m | head -20 | awk '{pid=$1; rss=$2; $1=$2=""; sub(/^  /,""); printf "%7d %7.0fMB  %s\n", pid, rss/1024, $0}'
  sub "Memory grouped by app (all helper processes summed)"
  ps -Ao rss=,comm= | awk '{
      rss=$1; $1=""; c=$0; sub(/^ /,"",c);
      if (match(c, /[^\/]+\.app\//)) { a=substr(c, RSTART, RLENGTH-1) } else { n=split(c, p, "/"); a=p[n] }
      m[a]+=rss; cnt[a]++ }
    END { for (a in m) printf "%.0f\t%d\t%s\n", m[a]/1024, cnt[a], a }' \
    | sort -rn | head -20 | awk -F'\t' '{printf "%7sMB  %3s procs  %s\n", $1, $2, $3}'
}

s_cpu() {
  hdr "CPU"
  echo "Load average (1/5/15m): $(sysctl -n vm.loadavg)"
  pmset -g therm 2>/dev/null | grep -v "^$" | sed 's/^/  /'
  sub "Top 15 processes by CPU (2-second sample)"
  tmo 20 top -l 2 -s 2 -n 15 -o cpu -stats pid,command,cpu,time,mem 2>/dev/null \
    | awk '/^PID/{blk++} blk==2' | head -16
  sub "Long-running processes with highest accumulated CPU time"
  ps -Ao time=,etime=,pid=,comm= | sort -t: -k1,1rn | head -10
  sub "Spotlight"
  mdutil -s / 2>/dev/null | tail -1
}

s_battery() {
  hdr "BATTERY & POWER"
  pmset -g batt 2>/dev/null
  system_profiler SPPowerDataType 2>/dev/null | grep -E "Cycle Count|Condition|Maximum Capacity|State of Charge|Charging|Connected|Wattage" | sed 's/^ */  /'
  sub "Power settings"
  pmset -g 2>/dev/null | grep -E "lowpowermode|powernap|displaysleep|sleep |tcpkeepalive|womp|standby" | sed 's/^ */  /'
  sub "Processes preventing sleep (assertions)"
  pmset -g assertions 2>/dev/null | grep -E "pid [0-9]+" | grep -E "Prevent|NoIdleSleep|NoDisplaySleep" | sed 's/^ */  /' | head -20
  sub "Top energy users (2-second sample, 'power' column)"
  tmo 20 top -l 2 -s 2 -n 10 -o power -stats pid,command,power,cpu 2>/dev/null \
    | awk '/^PID/{blk++} blk==2' | head -11
}

s_disk() {
  hdr "DISK"
  df -h / /System/Volumes/Data 2>/dev/null
  diskutil info / 2>/dev/null | grep -E "Container Total Space|Container Free Space|Volume Free Space|Purgeable" | sed 's/^ */  /'
  sub "Local Time Machine / APFS snapshots"
  tmutil listlocalsnapshots / 2>/dev/null | sed 's/^/  /'
  sub "Other mounted volumes"
  df -h 2>/dev/null | awk 'NR==1 || $NF ~ /^\/Volumes\//'
  sub "Home folder — top 20 items"
  DU_TIMEOUT=240 children "$H" 20
  sub "~/Library — top 15 items"
  DU_TIMEOUT=240 children "$H/Library" 15
  sub "~/Library/Application Support — top 15"
  children "$H/Library/Application Support" 15
  sub "~/Library/Containers — top 15"
  children "$H/Library/Containers" 15
  sub "~/Library/Group Containers — top 10"
  children "$H/Library/Group Containers" 10
}

s_caches() {
  hdr "CACHES & LOGS"
  sub "Totals"
  sizes "$H/Library/Caches" "/Library/Caches" "$H/Library/Logs" "/Library/Logs" \
        "/private/var/log" "$H/Library/Logs/DiagnosticReports" "/Library/Logs/DiagnosticReports" \
        "$H/.Trash" "$H/.cache"
  sub "~/Library/Caches — top 25"
  children "$H/Library/Caches" 25
  sub "Browser caches"
  MIN_KB=10240 sizes \
    "$H/Library/Caches/Google/Chrome" "$H/Library/Application Support/Google/Chrome" \
    "$H/Library/Caches/com.apple.Safari" "$H/Library/Caches/Firefox" \
    "$H/Library/Caches/company.thebrowser.Browser" "$H/Library/Application Support/Arc" \
    "$H/Library/Caches/BraveSoftware" "$H/Library/Application Support/BraveSoftware" \
    "$H/Library/Caches/Microsoft Edge" "$H/Library/Application Support/Microsoft Edge" \
    "$H/Library/Caches/com.operasoftware.Opera" "$H/Library/Caches/Vivaldi" \
    "$H/Library/Caches/zen" "$H/Library/Caches/Dia"
  sub "Chromium-family service-worker / code caches (safe to clear with browser quit)"
  find "$H/Library/Application Support" -maxdepth 5 \( -name "Service Worker" -o -name "Code Cache" -o -name "GPUCache" \) -type d 2>/dev/null \
    | while IFS= read -r d; do printf '%s\0' "$d"; done | xargs -0 -I{} sh -c 'du -skx "{}" 2>/dev/null' \
    | sort -rn | head -10 | while read -r kb p; do [ "$kb" -ge 51200 ] && printf "%s\t%s\n" "$(human "$kb")" "$p"; done
  sub "Electron app caches (Slack, Discord, Teams, Spotify, Notion, VS Code, Cursor…)"
  MIN_KB=51200 sizes \
    "$H/Library/Application Support/Slack/Cache" "$H/Library/Application Support/Slack/Service Worker" \
    "$H/Library/Application Support/discord/Cache" "$H/Library/Application Support/Microsoft/Teams" \
    "$H/Library/Containers/com.microsoft.teams2/Data/Library/Caches" \
    "$H/Library/Caches/com.spotify.client" "$H/Library/Application Support/Spotify/PersistentCache" \
    "$H/Library/Application Support/Notion/Cache" \
    "$H/Library/Application Support/Code/Cache" "$H/Library/Application Support/Code/CachedData" \
    "$H/Library/Application Support/Code/User/workspaceStorage" "$H/Library/Application Support/Code/logs" \
    "$H/Library/Application Support/Cursor/Cache" "$H/Library/Application Support/Cursor/CachedData" \
    "$H/Library/Application Support/Cursor/User/workspaceStorage" "$H/Library/Application Support/Cursor/logs" \
    "$H/Library/Application Support/Claude/Cache" "$H/Library/Application Support/Claude/vm_bundles" \
    "$H/Library/Application Support/zoom.us" "$H/Library/Application Support/Figma"
  sub "Diagnostic report count"
  echo "  user: $(ls "$H/Library/Logs/DiagnosticReports" 2>/dev/null | wc -l | tr -d ' ') files, system: $(ls /Library/Logs/DiagnosticReports 2>/dev/null | wc -l | tr -d ' ') files"
}

s_dev() {
  hdr "DEVELOPER TOOLS"
  sub "Xcode / Apple platforms"
  sizes "$H/Library/Developer/Xcode/DerivedData" "$H/Library/Developer/Xcode/Archives" \
        "$H/Library/Developer/Xcode/iOS DeviceSupport" "$H/Library/Developer/Xcode/watchOS DeviceSupport" \
        "$H/Library/Developer/Xcode/tvOS DeviceSupport" "$H/Library/Developer/Xcode/visionOS DeviceSupport" \
        "$H/Library/Developer/Xcode/macOS DeviceSupport" "$H/Library/Developer/Xcode/iOS Device Logs" \
        "$H/Library/Developer/CoreSimulator/Devices" "$H/Library/Developer/CoreSimulator/Caches" \
        "$H/Library/Developer/CoreSimulator/Volumes" "/Library/Developer/CoreSimulator/Volumes" \
        "/Library/Developer/CoreSimulator/Images" "$H/Library/Caches/com.apple.dt.Xcode" \
        "$H/Library/Developer/XCPGDevices" "$H/Library/Developer/DVTDownloads"
  if have xcrun; then
    echo "Unavailable simulators: $(tmo 20 xcrun simctl list devices unavailable 2>/dev/null | grep -c '(')"
    echo "Installed simulator runtimes:"; tmo 20 xcrun simctl runtime list 2>/dev/null | grep -E "^(iOS|watchOS|tvOS|visionOS|xrOS)" | sed 's/^/  /'
  fi
  sub "Package manager caches"
  sizes "$H/.npm" "$H/.npm/_cacache" "$H/Library/pnpm/store" "$H/.pnpm-store" "$H/.local/share/pnpm/store" \
        "$H/Library/Caches/pnpm" "$H/Library/Caches/Yarn" "$H/.yarn/berry/cache" "$H/.bun/install/cache" \
        "$H/.deno" "$H/Library/Caches/deno" \
        "$H/Library/Caches/pip" "$H/.cache/pip" "$H/Library/Caches/pypoetry" "$H/.cache/uv" "$H/.cache/pre-commit" \
        "$H/.conda/pkgs" "$H/miniconda3/pkgs" "$H/anaconda3/pkgs" "$H/miniforge3/pkgs" \
        "$H/.cargo/registry" "$H/.cargo/git" "$H/go/pkg/mod" "$H/Library/Caches/go-build" \
        "$H/.gradle/caches" "$H/.gradle/wrapper/dists" "$H/.m2/repository" "$H/.ivy2" "$H/.sbt" \
        "$H/Library/Caches/CocoaPods" "$H/.cocoapods/repos" "$H/Library/Caches/org.carthage.CarthageKit" \
        "$H/Library/Caches/org.swift.swiftpm" "$H/.swiftpm" \
        "$H/.gem" "$H/.bundle/cache" "$H/.composer/cache" "$H/Library/Caches/composer" \
        "$H/.nuget/packages" "$H/.dotnet" "$H/.hex" "$H/.mix" "$H/.stack" "$H/.cabal/packages" \
        "$H/Library/Caches/ms-playwright" "$H/.cache/puppeteer" "$H/Library/Caches/Cypress" \
        "$H/.expo" "$H/.turbo" "$H/.cache/turbo" "$H/Library/Caches/node-gyp" "$H/.node-gyp" \
        "$H/Library/Caches/typescript" "$H/.cache/huggingface" "$H/.cache/torch" "$H/.cache/selenium"
  sub "Language/runtime version managers (old versions pile up)"
  sizes "$H/.nvm/versions/node" "$H/.fnm/node-versions" "$H/.volta/tools" "$H/.local/share/mise/installs" \
        "$H/.asdf/installs" "$H/.pyenv/versions" "$H/.rbenv/versions" "$H/.rustup/toolchains" \
        "$H/.sdkman/candidates" "$H/.jenv/versions" "$H/.local/share/fnm/node-versions"
  for d in "$H/.nvm/versions/node" "$H/.pyenv/versions" "$H/.rbenv/versions" "$H/.rustup/toolchains" "$H/.local/share/mise/installs"; do
    [ -d "$d" ] && echo "  $(basename "$(dirname "$d")")/$(basename "$d"): $(ls "$d" | tr '\n' ' ')"
  done
  sub "Android / mobile"
  sizes "$H/Library/Android/sdk" "$H/.android/avd" "$H/.android/cache" "$H/Library/Caches/Google/AndroidStudio"* \
        "$H/Library/Application Support/Google/AndroidStudio"* "$H/flutter/bin/cache" "$H/.pub-cache"
  sub "Containers & VMs"
  sizes "$H/Library/Containers/com.docker.docker" "$H/.docker" "$H/.orbstack" "$H/Library/Group Containers/HUAQ24HBR6.dev.orbstack" \
        "$H/.colima" "$H/.lima" "$H/.local/share/containers" "$H/.minikube" "$H/.kind" \
        "$H/Parallels" "$H/Virtual Machines.localized" "$H/Library/Containers/com.utmapp.UTM" \
        "$H/.vagrant.d/boxes" "$H/VirtualBox VMs"
  if have docker && tmo 8 docker info >/dev/null 2>&1; then
    echo "Docker (running):"; tmo 30 docker system df 2>/dev/null | sed 's/^/  /'
    echo "  dangling images: $(tmo 15 docker images -f dangling=true -q 2>/dev/null | wc -l | tr -d ' ')  stopped containers: $(tmo 15 docker ps -aq -f status=exited 2>/dev/null | wc -l | tr -d ' ')"
  elif have docker; then echo "Docker installed but daemon not running (start it to measure images/volumes)."; fi
  sub "AI models"
  sizes "$H/.ollama/models" "$H/.lmstudio/models" "$H/.cache/lm-studio" "$H/Library/Application Support/LM Studio" \
        "$H/Library/Containers/com.apple.ml" "$H/.cache/whisper" "$H/Library/Application Support/DiffusionBee"
  have ollama && { echo "Ollama models:"; tmo 10 ollama list 2>/dev/null | sed 's/^/  /'; }
  sub "Editor extensions"
  sizes "$H/.vscode/extensions" "$H/.cursor/extensions" "$H/.vscode-insiders/extensions" \
        "$H/Library/Application Support/JetBrains" "$H/Library/Caches/JetBrains" "$H/Library/Logs/JetBrains"
}

s_projects() {
  hdr "STALE PROJECT BUILD ARTIFACTS"
  echo "(node_modules, virtualenvs, Rust target/, .next, build caches under project folders; 'age' = days since project last modified)"
  local roots=()
  for r in "$H/Documents" "$H/Developer" "$H/Projects" "$H/projects" "$H/code" "$H/Code" "$H/dev" "$H/src" \
           "$H/workspace" "$H/repos" "$H/git" "$H/GitHub" "$H/Sites" "$H/Desktop"; do
    [ -d "$r" ] && roots+=("$r")
  done
  [ ${#roots[@]} -eq 0 ] && { echo "No project roots found."; return; }
  echo "Scanned: ${roots[*]}"
  local tmp; tmp=$(mktemp)
  tmo 240 find "${roots[@]}" -maxdepth 7 -type d \
      \( -name node_modules -o -name .venv -o -name venv -o -name .next -o -name .nuxt -o -name .turbo \
         -o -name .parcel-cache -o -name .gradle -o -name Pods -o -name .dart_tool -o -name __pycache__ -o -name .tox \
         -o -name DerivedData -o -name .build -o \( -name target -a -exec test -e '{}/../Cargo.toml' \; \) \) \
      -prune -print 2>/dev/null | grep -v "/node_modules/.*/node_modules" > "$tmp"
  local n; n=$(wc -l < "$tmp" | tr -d ' ')
  echo "Found $n artifact folders. Top 40 by size:"
  local now; now=$(date +%s)
  while IFS= read -r d; do
    kb=$(DU_TIMEOUT=30 kb_of "$d") || continue
    [ -z "$kb" ] && continue
    proj=$(dirname "$d")
    # newest mtime among the project's top-level entries, ignoring the artifact dir itself
    m=$(find "$proj" -maxdepth 1 -mindepth 1 ! -name "$(basename "$d")" -exec stat -f %m {} + 2>/dev/null | sort -rn | head -1)
    age=$(( (now - ${m:-$now}) / 86400 ))
    printf "%s\t%s\t%s\n" "$kb" "$age" "$d"
  done < "$tmp" | sort -rn | head -40 | while IFS=$'\t' read -r kb age d; do
    printf "%7s  age %4sd  %s\n" "$(human "$kb")" "$age" "$d"
  done
  rm -f "$tmp"
}

s_brew() {
  hdr "HOMEBREW"
  have brew || { echo "Homebrew not installed."; return; }
  echo "Prefix: $(brew --prefix)  Version: $(brew --version | head -1)"
  sizes "$(brew --cache)" "$(brew --prefix)/Cellar" "$(brew --prefix)/Caskroom"
  echo "Formulae: $(brew list --formula | wc -l | tr -d ' ')  Casks: $(brew list --cask | wc -l | tr -d ' ')  Leaves (explicitly installed): $(brew leaves | wc -l | tr -d ' ')"
  sub "brew cleanup --dry-run (old versions + cache)"
  out=$(tmo 120 brew cleanup -n -s --prune=all 2>/dev/null | tail -3); echo "${out:-(nothing to remove)}"
  sub "brew autoremove --dry-run (orphaned dependencies)"
  out=$(tmo 60 brew autoremove -n 2>/dev/null | head -30); echo "${out:-(nothing to remove)}"
  sub "Outdated"
  out=$(tmo 60 brew outdated --verbose 2>/dev/null | head -40); echo "${out:-(all up to date)}"
  sub "Leaves (top-level formulae you installed — review for unused)"
  brew leaves 2>/dev/null | tr '\n' ' '; echo
  sub "Casks"
  brew list --cask 2>/dev/null | tr '\n' ' '; echo
  sub "Services"
  tmo 30 brew services list 2>/dev/null
  sub "Multiple installed versions"
  for f in "$(brew --prefix)/Cellar"/*; do n=$(ls "$f" 2>/dev/null | wc -l | tr -d ' '); [ "$n" -gt 1 ] && echo "  $(basename "$f"): $(ls "$f" | tr '\n' ' ')"; done
  sub "brew doctor"
  tmo 120 brew doctor 2>&1 | grep -E "^Warning|^  " | head -40
}

s_apps() {
  hdr "APPLICATIONS"
  echo "(last-used date from Spotlight; 'never' = no record; MAS = Mac App Store; apple = Apple-made)"
  local casks="" now; now=$(date +%s)
  have brew && casks=$(brew list --cask 2>/dev/null | tr '\n' ' ')
  local tmp; tmp=$(mktemp)
  for app in /Applications/*.app /Applications/*/*.app "$H/Applications"/*.app "$H/Applications"/*/*.app; do
    [ -d "$app" ] || continue
    case "$app" in /Applications/Utilities/*) continue;; esac
    lu=$(mdls -raw -name kMDItemLastUsedDate "$app" 2>/dev/null)
    if [ -z "$lu" ] || [ "$lu" = "(null)" ]; then days=99999; lus="never"
    else lus=${lu%% *}; ts=$(date -j -f "%Y-%m-%d %H:%M:%S %z" "$lu" +%s 2>/dev/null || echo "$now"); days=$(( (now - ts) / 86400 )); fi
    kb=$(DU_TIMEOUT=30 kb_of "$app"); kb=${kb:-0}
    src="-"; [ -d "$app/Contents/_MASReceipt" ] && src="MAS"
    bid=$(defaults read "$app/Contents/Info" CFBundleIdentifier 2>/dev/null)
    case "$bid" in com.apple.*) src="apple";; esac
    printf "%s\t%s\t%s\t%s\t%s\t%s\n" "$days" "$lus" "$kb" "$src" "$app" "$bid" >> "$tmp"
  done
  echo "Installed apps: $(wc -l < "$tmp" | tr -d ' ')"
  sub "Apps not used in 90+ days (oldest first)"
  printf "%-11s %7s %-5s %s\n" "last used" "size" "src" "app"
  sort -rn "$tmp" | awk -F'\t' '$1>=90 && $4!="apple"' | while IFS=$'\t' read -r d lus kb src app bid; do
    printf "%-11s %7s %-5s %s\n" "$lus" "$(human "$kb")" "$src" "$app"
  done
  sub "Largest apps"
  sort -t$'\t' -k3 -rn "$tmp" | head -15 | while IFS=$'\t' read -r d lus kb src app bid; do
    printf "%7s  last used %-11s %s\n" "$(human "$kb")" "$lus" "$app"
  done
  sub "Possible leftovers of uninstalled apps (Containers / Application Support / Preferences with no matching installed app)"
  cut -f6 "$tmp" | grep -v '^$' | sort -u > "$tmp.ids"
  for c in "$H/Library/Containers"/*; do
    b=$(basename "$c")
    case "$b" in com.apple.*|*.apple.*) continue;; esac
    grep -qxF "$b" "$tmp.ids" && continue
    # helpers/extensions share the parent app's bundle-id prefix
    pfx=$(echo "$b" | cut -d. -f1-3); grep -q "^$pfx" "$tmp.ids" && continue
    kb=$(DU_TIMEOUT=20 kb_of "$c"); [ -n "${kb:-}" ] && [ "$kb" -ge 10240 ] && printf "%7s  %s\n" "$(human "$kb")" "$c"
  done | sort -rh | head -25
  echo "Application Support folders >100MB (match names against the installed app list yourself):"
  MIN_KB=102400 children "$H/Library/Application Support" 30 | sed 's/^/  /'
  echo "Installed app names (for matching): $(cut -f5 "$tmp" | xargs -I{} basename {} .app 2>/dev/null | tr '\n' ',' )"
  rm -f "$tmp" "$tmp.ids"
}

s_startup() {
  hdr "STARTUP, LOGIN ITEMS & BACKGROUND"
  sub "Login items (System Events)"
  tmo 10 osascript -e 'tell application "System Events" to get the name of every login item' 2>/dev/null || echo "  (not readable — check System Settings > General > Login Items)"
  sub "Background task management (sfltool dumpbtm, non-Apple)"
  tmo 20 sfltool dumpbtm 2>/dev/null | awk '
      /^ *#[0-9]+:/ {if (n!="" && dev!~/Apple/) printf "  %-40s %-28s %-14s %s\n", n, dev, typ, disp; n=dev=typ=disp=""}
      /^ *Name:/ {sub(/^ *Name: */,""); n=$0}
      /Developer Name:/ {sub(/^.*Developer Name: */,""); dev=$0}
      /^ *Type:/ {sub(/^ *Type: */,""); typ=$0}
      /Disposition:/ {sub(/^.*Disposition: */,""); disp=$0}
      END {if (n!="" && dev!~/Apple/) printf "  %-40s %-28s %-14s %s\n", n, dev, typ, disp}' | sort -u | head -60
  [ "${PIPESTATUS[0]:-0}" != 0 ] && echo "  (sfltool needs admin on this macOS — skip)"
  for d in "$H/Library/LaunchAgents" "/Library/LaunchAgents" "/Library/LaunchDaemons"; do
    sub "$d"
    ls -1 "$d" 2>/dev/null | sed 's/^/  /'
  done
  sub "Loaded non-Apple launchd jobs (user domain; PID '-' = loaded but not running; status !=0 = crashing/failing)"
  launchctl list 2>/dev/null | awk 'NR>1 && $3 !~ /^com\.apple\./ && $3 !~ /^application\.com\.apple/' | head -60
  sub "Third-party system extensions"
  systemextensionsctl list 2>/dev/null | grep -v "com.apple" | grep -E "\[" | sed 's/^/  /'
  sub "Third-party kernel extensions"
  tmo 20 kmutil showloaded --list-only 2>/dev/null | grep -v com.apple | sed 's/^/  /' | head
  sub "Privileged helper tools"
  ls -1 /Library/PrivilegedHelperTools 2>/dev/null | sed 's/^/  /'
}

s_processes() {
  hdr "PROCESSES"
  echo "Total processes: $(ps -A | wc -l | tr -d ' ')"
  sub "Zombie / stuck processes"
  ps -Ao pid=,ppid=,stat=,etime=,comm= | awk '$3 ~ /Z/ || $3 ~ /U/' | head -20
  sub "Non-Apple processes running (grouped by app, sorted by RSS)"
  ps -Ao rss=,comm= | grep -v -E "/System/|/usr/(s)?bin/|/usr/libexec/|/sbin/" | awk '{
      rss=$1; $1=""; c=$0; sub(/^ /,"",c);
      if (match(c, /[^\/]+\.app\//)) a=substr(c,RSTART,RLENGTH-1); else { n=split(c,p,"/"); a=p[n] }
      m[a]+=rss; k[a]++ } END { for (a in m) printf "%.0f\t%d\t%s\n", m[a]/1024, k[a], a }' \
    | sort -rn | head -30 | awk -F'\t' '{printf "%7sMB  %3s procs  %s\n", $1, $2, $3}'
  sub "Processes running from apps that are not currently open as foreground apps (helpers/updaters)"
  ps -Ao pid=,comm= | grep -iE "update|helper|agent|daemon|sync" | grep -v -E "/System/|/usr/" | awk '{$1=""; print}' | sed 's/^ //' | sort | uniq -c | sort -rn | head -25
}

s_files() {
  hdr "USER FILES WORTH REVIEWING"
  sub "Totals"
  sizes "$H/Downloads" "$H/Desktop" "$H/Movies" "$H/Music" "$H/Pictures" \
        "$H/Library/Application Support/MobileSync/Backup" "$H/Library/Messages/Attachments" \
        "$H/Library/Mail" "$H/Library/Containers/com.apple.mail/Data/Library/Mail Downloads" \
        "$H/Library/Mobile Documents" "$H/Library/CloudStorage" \
        "$H/Music/Music/Media.localized" "$H/Library/Application Support/com.apple.sharedfilelist" \
        "$H/Library/Application Support/Steam" "$H/Library/Application Support/Epic" \
        "$H/Library/Application Support/Adobe" "$H/Library/Caches/Adobe" \
        "$H/Library/Containers/com.apple.garageband10" "/Library/Application Support/GarageBand" \
        "/Library/Application Support/Logic" "/Library/Audio/Apple Loops"
  sub "Photos libraries"
  for p in "$H/Pictures"/*.photoslibrary; do [ -e "$p" ] && total "$p"; done
  sub "iOS device backups"
  ls -la "$H/Library/Application Support/MobileSync/Backup" 2>&1 | tail -n +4 | sed 's/^/  /' | head
  sub "Downloads — installers (.dmg .pkg .zip .xip .iso)"
  find "$H/Downloads" -maxdepth 2 -type f \( -iname "*.dmg" -o -iname "*.pkg" -o -iname "*.xip" -o -iname "*.iso" -o -iname "*.zip" \) \
    -exec du -sk {} + 2>/dev/null | sort -rn | head -20 | while read -r kb p; do printf "%7s  %s\n" "$(human "$kb")" "$p"; done
  sub "Downloads — files untouched for 180+ days (top 25 by size)"
  find "$H/Downloads" -maxdepth 2 -mindepth 1 -atime +180 -mtime +180 -exec du -sk {} + 2>/dev/null | sort -rn | head -25 \
    | while read -r kb p; do printf "%7s  %s\n" "$(human "$kb")" "$p"; done
  echo "Downloads item count: $(ls -1 "$H/Downloads" 2>/dev/null | wc -l | tr -d ' ')"
  sub "Desktop screenshots / screen recordings"
  echo "  $(find "$H/Desktop" -maxdepth 1 \( -name "Screenshot*" -o -name "Screen Shot*" -o -name "Screen Recording*" -o -name "Capture d*" \) 2>/dev/null | wc -l | tr -d ' ') files"
  sub "Single files larger than 1 GB in home (excluding Photos/Music libraries and VM bundles)"
  tmo 240 find "$H" -xdev -type f -size +1G \
      -not -path "*/.photoslibrary/*" -not -path "*.photoslibrary/*" -not -path "$H/Library/Mobile Documents/*" \
      -not -path "$H/Library/CloudStorage/*" -not -path "$H/.Trash/*" 2>/dev/null \
    | while IFS= read -r f; do kb=$(du -sk "$f" 2>/dev/null | awk '{print $1}'); m=$(stat -f %Sm -t %Y-%m-%d "$f"); printf "%s\t%s\t%s\n" "$kb" "$m" "$f"; done \
    | awk -F'\t' '$1>=524288' | sort -rn | head -30 | while IFS=$'\t' read -r kb m f; do printf "%7s  %s  %s\n" "$(human "$kb")" "$m" "$f"; done
  sub "Trash"
  total "$H/.Trash" || echo "  (DENIED or empty)"
}

s_maintenance() {
  hdr "MAINTENANCE"
  sub "macOS software updates"
  tmo 90 softwareupdate --list 2>&1 | grep -E "\*|Title|No new" | head -10
  have mas && { sub "App Store updates (mas)"; tmo 60 mas outdated 2>/dev/null | head; }
  sub "Global updater (topgrade)"
  if have topgrade; then echo "  installed: $(topgrade --version 2>/dev/null | head -1)"; else echo "  not installed (brew install topgrade)"; fi
  sub "Time Machine"
  tmutil destinationinfo 2>/dev/null | grep -E "Name|Kind" | sed 's/^/  /'; tmutil latestbackup 2>/dev/null | sed 's/^/  latest: /'
  sub "FileVault / SIP / Gatekeeper"
  fdesetup status 2>/dev/null; csrutil status 2>/dev/null; spctl --status 2>/dev/null
  sub "Free space trend helpers"
  echo "  Purgeable space is reclaimed automatically by macOS when needed; it is not 'used'."
}

ALL="system memory cpu battery disk caches dev projects brew apps startup processes files maintenance"
SECTIONS=${*:-all}; [ "$SECTIONS" = "all" ] && SECTIONS=$ALL
echo "# clean-my-mac audit — $(date '+%Y-%m-%d %H:%M')"
for s in $SECTIONS; do
  case " $ALL " in *" $s "*) "s_$s";; *) echo "unknown section: $s" >&2;; esac
done
echo; echo "# end of audit"
