#!/bin/bash
set -u
export HOMEBREW_NO_AUTO_UPDATE=1 HOMEBREW_NO_ENV_HINTS=1 LC_ALL=C
H=$HOME

tmo() { local t=$1; shift; perl -e 'alarm shift; exec @ARGV' "$t" "$@"; }
have() { command -v "$1" >/dev/null 2>&1; }
hdr() { printf "\n## %s\n" "$1"; }
sub() { printf "\n### %s\n" "$1"; }
human() { awk -v k="$1" 'BEGIN{ if (k>=1048576) printf "%.1fG", k/1048576; else if (k>=1024) printf "%.0fM", k/1024; else printf "%dK", k }'; }

# sizes PATH...: "size<TAB>path" sorted desc, skipping < MIN_KB; unreadable paths listed as DENIED
sizes() {
  local p kb rows="" denied=""
  for p in "$@"; do
    [ -e "$p" ] || continue
    kb=$(tmo "${DU_TIMEOUT:-90}" du -skx "$p" 2>/dev/null | cut -f1)
    if [ -z "$kb" ]; then denied="$denied ${p##*/},"; else rows="$rows$kb $p"$'\n'; fi
  done
  printf %s "$rows" | awk -v m="${MIN_KB:-1024}" '$1>=m' | sort -rn | head -n "${TOP:-1000}" |
    while read -r kb p; do printf "%s\t%s\n" "$(human "$kb")" "$p"; done
  [ -n "$denied" ] && echo "DENIED or timed out (Full Disk Access may be needed):${denied%,}"
}
children() { [ -d "$1" ] || return 0; local l=(); while IFS= read -r -d '' f; do l+=("$f"); done < <(find "$1" -mindepth 1 -maxdepth 1 -print0 2>/dev/null); [ ${#l[@]} -gt 0 ] && TOP=${2:-15} sizes "${l[@]}"; }

s_system() {
  hdr SYSTEM
  sw_vers
  echo "Model: $(sysctl -n hw.model)  Chip: $(sysctl -n machdep.cpu.brand_string)  RAM: $(( $(sysctl -n hw.memsize) / 1073741824 )) GB  Cores: $(sysctl -n hw.ncpu)"
  echo "Uptime: $(uptime | sed 's/^ *//')"
}

s_memory() {
  hdr MEMORY
  memory_pressure 2>/dev/null | grep -E "free percentage|Swapins|Swapouts|compressor" | sed 's/^ *//'
  echo "Swap: $(sysctl -n vm.swapusage)"
  sub "Memory by app (helpers summed, MB)"
  ps -Ao rss=,comm= | awk '{ rss=$1; $1=""; c=substr($0,2)
      if (match(c, /[^\/]+\.app\//)) a=substr(c, RSTART, RLENGTH-1); else { n=split(c, p, "/"); a=p[n] }
      m[a]+=rss; k[a]++ } END { for (a in m) printf "%7.0f MB %3d procs  %s\n", m[a]/1024, k[a], a }' | sort -rn | head -20
}

s_cpu() {
  hdr CPU
  echo "Load (1/5/15m): $(sysctl -n vm.loadavg)"
  pmset -g therm 2>/dev/null | grep -i "limit\|warning" | sed 's/^/  /'
  sub "Top processes by CPU (2 s sample)"
  tmo 20 top -l 2 -s 2 -n 15 -o cpu -stats pid,command,cpu,time,mem 2>/dev/null | awk '/^PID/{b++} b==2' | head -16
  sub "Highest accumulated CPU time"
  ps -Ao time=,etime=,pid=,comm= | sort -t: -k1,1rn | head -10
  sub "Zombie / stuck processes"
  ps -Ao pid=,ppid=,stat=,etime=,comm= | awk '$3 ~ /Z|U/' | head -10
  echo "Spotlight: $(mdutil -s / 2>/dev/null | tail -1)"
}

s_battery() {
  hdr "BATTERY & POWER"
  pmset -g batt 2>/dev/null
  system_profiler SPPowerDataType 2>/dev/null | grep -E "Cycle Count|Condition|Maximum Capacity|Wattage" | sed 's/^ */  /'
  pmset -g 2>/dev/null | grep -E "lowpowermode|powernap|tcpkeepalive|displaysleep" | sed 's/^ */  /'
  sub "Sleep blockers (assertions)"
  pmset -g assertions 2>/dev/null | grep -E "pid [0-9]+" | grep -E "Prevent|NoIdleSleep|NoDisplaySleep" | head -15
  sub "Top energy users (2 s sample)"
  tmo 20 top -l 2 -s 2 -n 10 -o power -stats pid,command,power,cpu 2>/dev/null | awk '/^PID/{b++} b==2' | head -11
}

s_disk() {
  hdr DISK
  df -h /System/Volumes/Data
  diskutil info / 2>/dev/null | grep -E "Container (Total|Free) Space|Purgeable" | sed 's/^ */  /'
  sub "Local snapshots"; tmutil listlocalsnapshots / 2>/dev/null
  sub "Home — top 20"; DU_TIMEOUT=240 children "$H" 20
  sub "~/Library — top 15"; DU_TIMEOUT=240 children "$H/Library" 15
  sub "Application Support — top 15"; children "$H/Library/Application Support" 15
  sub "Containers — top 10"; children "$H/Library/Containers" 10
  sub "Group Containers — top 10"; children "$H/Library/Group Containers" 10
}

s_caches() {
  hdr "CACHES & LOGS"
  sizes "$H/Library/Caches" /Library/Caches "$H/Library/Logs" /Library/Logs /private/var/log "$H/.cache" "$H/.Trash"
  sub "~/Library/Caches — top 25"; children "$H/Library/Caches" 25
  sub "~/.cache — top 10"; children "$H/.cache" 10
  sub "Browser/Electron caches > 50 MB (Cache, Code Cache, GPUCache, Service Worker, CachedData)"
  find "$H/Library/Application Support" -maxdepth 5 -type d \( -name Cache -o -name "Code Cache" -o -name GPUCache -o -name "Service Worker" -o -name CachedData \) -prune -print0 2>/dev/null |
    xargs -0 du -skx 2>/dev/null | awk '$1>=51200' | sort -rn | head -20 | while read -r kb p; do printf "%s\t%s\n" "$(human "$kb")" "$p"; done
  echo "Diagnostic reports: $(ls "$H/Library/Logs/DiagnosticReports" 2>/dev/null | wc -l | tr -d ' ') user, $(ls /Library/Logs/DiagnosticReports 2>/dev/null | wc -l | tr -d ' ') system"
}

s_dev() {
  hdr "DEVELOPER TOOLS"
  sub "Xcode / simulators"
  local X=$H/Library/Developer
  sizes "$X/Xcode/DerivedData" "$X/Xcode/Archives" "$X/Xcode/"*DeviceSupport "$X/CoreSimulator/Devices" "$X/CoreSimulator/Caches" \
        /Library/Developer/CoreSimulator/Volumes /Library/Developer/CoreSimulator/Images "$H/Library/Caches/com.apple.dt.Xcode"
  if have xcrun; then
    echo "Unavailable simulators: $(tmo 20 xcrun simctl list devices unavailable 2>/dev/null | grep -c '(')"
    tmo 20 xcrun simctl runtime list 2>/dev/null | grep -E "^(iOS|watchOS|tvOS|visionOS|xrOS)" | sed 's/^/  runtime: /'
  fi
  sub "Package manager and tool caches"
  sizes "$H/.npm" "$H/Library/pnpm/store" "$H/.pnpm-store" "$H/.local/share/pnpm/store" "$H/Library/Caches/Yarn" "$H/.yarn/berry/cache" \
        "$H/.bun/install/cache" "$H/Library/Caches/deno" "$H/Library/Caches/pip" "$H/.cache/uv" "$H/Library/Caches/pypoetry" \
        "$H"/{.conda,miniconda3,anaconda3,miniforge3}/pkgs "$H/.cargo/registry" "$H/.cargo/git" "$H/go/pkg/mod" "$H/Library/Caches/go-build" \
        "$H/.gradle/caches" "$H/.m2/repository" "$H/Library/Caches/CocoaPods" "$H/Library/Caches/org.swift.swiftpm" "$H/.gem" \
        "$H/.nuget/packages" "$H/Library/Caches/ms-playwright" "$H/Library/Caches/Cypress" "$H/Library/Caches/mise"
  sub "Runtime version managers"
  local d
  for d in "$H/.nvm/versions/node" "$H/.local/share/fnm/node-versions" "$H/.volta/tools" "$H/.local/share/mise/installs" \
           "$H/.asdf/installs" "$H/.pyenv/versions" "$H/.rbenv/versions" "$H/.rustup/toolchains" "$H/.sdkman/candidates"; do
    [ -d "$d" ] && printf "%s\t%s: %s\n" "$(sizes "$d" | cut -f1)" "$d" "$(ls "$d" | tr '\n' ' ')"
  done
  sub "Android, containers, VMs, AI models, editors"
  sizes "$H/Library/Android/sdk" "$H/.android/avd" "$H/Library/Containers/com.docker.docker" "$H/.orbstack" "$H/.colima" "$H/.lima" \
        "$H/Parallels" "$H/Library/Containers/com.utmapp.UTM" "$H/.ollama/models" "$H/.lmstudio/models" "$H/.cache/huggingface" \
        "$H/.vscode/extensions" "$H/.cursor/extensions" "$H/Library/Caches/JetBrains"
  if have docker && tmo 8 docker info >/dev/null 2>&1; then tmo 30 docker system df
  elif have docker; then echo "Docker daemon not running (start it to measure images/volumes)."; fi
  have ollama && tmo 10 ollama list 2>/dev/null
}

s_projects() {
  hdr "PROJECT BUILD ARTIFACTS (age = days since the project was last modified)"
  local roots=() r
  for r in Documents Developer Projects projects code Code dev src workspace repos git GitHub Desktop; do [ -d "$H/$r" ] && roots+=("$H/$r"); done
  [ ${#roots[@]} -eq 0 ] && { echo "No project roots found."; return; }
  echo "Scanned: ${roots[*]}"
  local now; now=$(date +%s)
  tmo 240 find "${roots[@]}" -maxdepth 7 -type d \( -name node_modules -o -name .venv -o -name venv -o -name .next -o -name .nuxt \
      -o -name .turbo -o -name Pods -o -name .dart_tool -o -name .build -o -name .gradle -o -name DerivedData \
      -o \( -name target -a -exec test -e '{}/../Cargo.toml' \; \) \) -prune -print 2>/dev/null |
  while IFS= read -r d; do
    kb=$(du -skx "$d" 2>/dev/null | cut -f1); [ -n "$kb" ] || continue
    m=$(find "${d%/*}" -mindepth 1 -maxdepth 1 ! -name "${d##*/}" -exec stat -f %m {} + 2>/dev/null | sort -rn | head -1)
    printf "%s\t%s\t%s\n" "$kb" $(( (now - ${m:-$now}) / 86400 )) "$d"
  done | sort -rn | head -40 | while IFS=$'\t' read -r kb age d; do printf "%7s  age %4sd  %s\n" "$(human "$kb")" "$age" "$d"; done
}

s_brew() {
  hdr HOMEBREW
  have brew || { echo "not installed"; return; }
  local P; P=$(brew --prefix)
  sizes "$(brew --cache)" "$P/Cellar" "$P/Caskroom"
  echo "Formulae: $(brew list --formula | wc -l | tr -d ' ')  Casks: $(brew list --cask | wc -l | tr -d ' ')"
  sub "cleanup --dry-run"; tmo 120 brew cleanup -n -s --prune=all 2>/dev/null | tail -3
  sub "autoremove --dry-run"; tmo 60 brew autoremove -n 2>/dev/null | head -20
  sub "Outdated"; tmo 60 brew outdated --verbose 2>/dev/null | head -40
  sub "Leaves"; brew leaves | tr '\n' ' '; echo
  sub "Casks"; brew list --cask | tr '\n' ' '; echo
  sub "Services"; tmo 30 brew services list 2>/dev/null
  sub "Doctor"; tmo 120 brew doctor 2>&1 | grep -E "^Warning" | head -15
}

s_apps() {
  hdr APPLICATIONS
  local tmp app lu days kb bid now; tmp=$(mktemp); now=$(date +%s)
  for app in /Applications/*.app /Applications/*/*.app "$H/Applications"/*.app; do
    [ -d "$app" ] || continue
    bid=$(defaults read "$app/Contents/Info" CFBundleIdentifier 2>/dev/null)
    lu=$(mdls -raw -name kMDItemLastUsedDate "$app" 2>/dev/null)
    if [ -z "$lu" ] || [ "$lu" = "(null)" ]; then days=99999 lu=never
    else days=$(( (now - $(date -j -f "%Y-%m-%d %H:%M:%S %z" "$lu" +%s)) / 86400 )); lu=${lu%% *}; fi
    kb=$(du -sk "$app" 2>/dev/null | cut -f1)
    printf "%s\t%s\t%s\t%s\t%s\n" "$days" "$lu" "${kb:-0}" "$app" "$bid" >> "$tmp"
  done
  echo "Apps: $(wc -l < "$tmp" | tr -d ' ')"
  sub "Not used in 90+ days (Spotlight last-used; 'never' may mean no data)"
  sort -rn "$tmp" | awk -F'\t' '$1>=90 && $5 !~ /^com\.apple\./' | while IFS=$'\t' read -r d lu kb app bid; do printf "%-10s %7s  %s\n" "$lu" "$(human "$kb")" "$app"; done
  sub "Largest apps"
  sort -t$'\t' -k3 -rn "$tmp" | head -10 | while IFS=$'\t' read -r d lu kb app bid; do printf "%7s  %s\n" "$(human "$kb")" "$app"; done
  sub "Containers with no installed app (possible leftovers, >10 MB)"
  for c in "$H/Library/Containers"/*; do
    b=${c##*/}; case $b in com.apple.*|*.apple.*) continue ;; esac
    cut -f5 "$tmp" | grep -q "^$(echo "$b" | cut -d. -f1-3)" && continue
    MIN_KB=10240 sizes "$c"
  done | grep -v DENIED | sort -rh | head -20
  echo "Installed app names (match Application Support folders against these): $(cut -f4 "$tmp" | sed 's|.*/||; s|\.app$||' | tr '\n' ',')"
  rm -f "$tmp"
}

s_startup() {
  hdr "LOGIN ITEMS & BACKGROUND"
  sub "Login items"
  tmo 10 osascript -e 'tell application "System Events" to get the name of every login item' 2>/dev/null || echo "(not readable: see System Settings → General → Login Items)"
  for d in "$H/Library/LaunchAgents" /Library/LaunchAgents /Library/LaunchDaemons /Library/PrivilegedHelperTools; do sub "$d"; ls -1 "$d" 2>/dev/null; done
  sub "Loaded non-Apple launchd jobs (PID - with status ≠ 0 = failing)"
  launchctl list | awk 'NR>1 && $3 !~ /com\.apple\./' | head -50
  sub "Third-party system extensions"
  systemextensionsctl list 2>/dev/null | grep "\[" | grep -v com.apple
}

s_files() {
  hdr "USER FILES"
  sizes "$H/Downloads" "$H/Desktop" "$H/Movies" "$H/Music" "$H/Pictures" "$H/Library/Application Support/MobileSync/Backup" \
        "$H/Library/Messages/Attachments" "$H/Library/Mail" "$H/Library/Mobile Documents" "$H/Library/CloudStorage" \
        "/Library/Application Support/GarageBand" "/Library/Application Support/Logic" "/Library/Audio/Apple Loops"
  sub "Downloads: installers and files untouched 180+ days"
  find "$H/Downloads" -maxdepth 2 -mindepth 1 \( -iname "*.dmg" -o -iname "*.pkg" -o -iname "*.xip" -o -iname "*.iso" -o -iname "*.zip" -o \( -atime +180 -mtime +180 \) \) \
    -exec du -sk {} + 2>/dev/null | sort -rn | head -25 | while read -r kb p; do printf "%7s  %s\n" "$(human "$kb")" "$p"; done
  sub "Files > 1 GB in home (excluding Photos, iCloud, Trash)"
  tmo 240 find "$H" -xdev -type f -size +1G -not -path "*.photoslibrary/*" -not -path "$H/Library/Mobile Documents/*" \
      -not -path "$H/Library/CloudStorage/*" -not -path "$H/.Trash/*" -exec stat -f "%z %Sm %N" -t %Y-%m-%d {} + 2>/dev/null |
    sort -rn | head -30 | while read -r b m f; do printf "%7s  %s  %s\n" "$(human $((b / 1024)))" "$m" "$f"; done
}

s_maintenance() {
  hdr MAINTENANCE
  sub "macOS updates"; tmo 90 softwareupdate --list 2>&1 | grep -E "\*|Title|No new" | head -10
  have mas && { sub "App Store updates"; tmo 60 mas outdated 2>/dev/null | head; }
  echo "topgrade: $(have topgrade && topgrade --version 2>/dev/null | head -1 || echo 'not installed')"
  sub "Time Machine"; tmutil destinationinfo 2>/dev/null | grep -E "Name|Kind"; tmutil latestbackup 2>/dev/null
  sub "Security"; fdesetup status; csrutil status; spctl --status 2>/dev/null
}

ALL="system memory cpu battery disk caches dev projects brew apps startup files maintenance"
echo "# clean-my-mac audit — $(date '+%Y-%m-%d %H:%M')"
for s in ${*:-$ALL}; do
  case " $ALL " in *" $s "*) "s_$s" ;; *) echo "unknown section: $s" >&2 ;; esac
done
echo; echo "# end of audit"
