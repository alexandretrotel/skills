#!/usr/bin/env bash
set -u
export LC_ALL=C NO_UPDATE_NOTIFIER=1 COREPACK_ENABLE_DOWNLOAD_PROMPT=0
cd "${1:-.}" || exit 1

hdr()  { printf '\n== %s\n' "$1"; }
grepf() { local f=$1; shift; [ -f "$f" ] && grep -nE "$@" "$f" | sed "s|^|  $f:|"; }
pkg()  { [ -f package.json ] && command -v node >/dev/null && node -e "const p=require('./package.json');$1"; }

AGE='minimum[-_]?release[-_]?age|minimumReleaseAge|min-release-age|npmMinimalAgeGate|npmPreapprovedPackages|exclude-newer|install_before|minimumDependencyAge|cooldown|stabilityDays|^ *before *='
RUNTIMES='node|nodejs|python|rust|go|golang|ruby|java|bun|deno|erlang|elixir|dotnet|swift|dart|flutter|zig|php'
MANAGERS='pnpm|npm|yarn|uv|poetry|gradle|maven'

echo "project: $(pwd)"
git rev-parse --git-dir >/dev/null 2>&1 && echo "git: $(git branch --show-current), $(git status --porcelain | wc -l | tr -d ' ') uncommitted change(s)"

hdr "manifests, lockfiles, version files (nested included; handle unfamiliar ones too)"
FILES=$(find . -maxdepth 5 \( -name node_modules -o -name .git -o -name target -o -name vendor -o -name dist -o -name build \
    -o -name .venv -o -name venv -o -name .next -o -name Pods -o -name .gradle \) -prune -o -type f \( \
    -name package.json -o -name '*lock*' -o -name '*.lock' -o -name '*.toml' -o -name 'requirements*.txt' -o -name '*.gradle*' \
    -o -name pom.xml -o -name go.mod -o -name Gemfile -o -name composer.json -o -name '*.csproj' -o -name global.json \
    -o -name Package.swift -o -name Podfile -o -name pubspec.yaml -o -name mix.exs -o -name '*.nix' -o -name '*.cabal' \
    -o -name stack.yaml -o -name 'Dockerfile*' -o -name '*compose*.y*ml' -o -name .pre-commit-config.yaml \
    -o -name pnpm-workspace.yaml -o -name .npmrc -o -name .yarnrc.yml -o -name '.*-version' -o -name .nvmrc \
    -o -name .tool-versions -o -name 'renovate*.json' -o -name '.renovaterc*' -o -name 'dependabot.y*ml' -o -name Chart.yaml \) \
    -print | sed 's|^\./||' | sort)
echo "$FILES" | sed 's/^/  /' | head -80

hdr "package-manager pins (dependency pass)"
pkg "const o={packageManager:p.packageManager,'devEngines.packageManager':p.devEngines?.packageManager};for(const k of ['pnpm','npm','yarn'])o['engines.'+k]=p.engines?.[k];for(const[k,v]of Object.entries(o))if(v)console.log('  package.json '+k+': '+JSON.stringify(v))"
grepf gradle/wrapper/gradle-wrapper.properties distributionUrl
grepf Gemfile.lock -A1 'BUNDLED WITH'
grepf mise.toml -i "^\s*\"?($MANAGERS)\"?\s*="
grepf .tool-versions -i "^($MANAGERS) "

hdr "runtime pins (ask before changing any)"
pkg "const o={};for(const k of ['node','bun','deno'])o['engines.'+k]=p.engines?.[k];o['devEngines.runtime']=p.devEngines?.runtime;o.volta=p.volta;const d={...p.dependencies,...p.devDependencies};for(const k of ['@types/node','@types/bun'])o[k]=d[k];for(const[k,v]of Object.entries(o))if(v)console.log('  package.json '+k+': '+JSON.stringify(v))"
for f in $FILES; do
  case ${f##*/} in
    mise.toml|.mise.toml) grepf "$f" -i "^\s*\"?($RUNTIMES)\"?\s*=" ;;
    .tool-versions) grepf "$f" -i "^($RUNTIMES) " ;;
    .nvmrc|.node-version|.python-version|.ruby-version|.bun-version|.java-version|.fvmrc|rust-toolchain) echo "  $f: $(head -1 "$f")" ;;
    rust-toolchain.toml) grepf "$f" channel ;;
    Cargo.toml) grepf "$f" '^rust-version' ;;
    pyproject.toml) grepf "$f" '^(requires-python|python) *=' ;;
    go.mod) grepf "$f" '^(go|toolchain) ' ;;
    global.json) grepf "$f" '"version"' ;;
    Gemfile) grepf "$f" '^ruby ' ;;
    Dockerfile*) grepf "$f" '^FROM ' ;;
  esac
done
[ -d .github/workflows ] && grep -rnE '[a-z]+-version:|toolchain:' .github/workflows | sed 's/^/  /' | head -15

hdr "release-age cutoffs"
for f in $FILES .bundle/config bunfig.toml deno.json .github/renovate.json ~/.npmrc ~/.bunfig.toml ~/.yarnrc.yml \
         ~/.config/uv/uv.toml ~/.config/mise/config.toml ~/.config/pnpm/rc ~/Library/Preferences/pnpm/rc; do
  case $f in *lock*) ;; *) grepf "$f" -i "$AGE" ;; esac
done
command -v pnpm >/dev/null && echo "  pnpm minimumReleaseAge (effective): $(pnpm config get minimumReleaseAge 2>/dev/null)"
command -v npm >/dev/null && echo "  npm min-release-age (effective): $(npm config get min-release-age 2>/dev/null)"

hdr "github actions"
grep -rhoE 'uses:\s*[^[:space:]#]+@[^[:space:]]+(\s*#.*)?' .github 2>/dev/null | sed -E 's/uses:\s*//' | sort | uniq -c | sort -rn || echo "  none"

hdr "verification"
pkg "for(const[k,v]of Object.entries(p.scripts||{}))if(/^(lint|typecheck|check|test|build)/.test(k))console.log('  '+k+': '+v)"
[ -f Makefile ] && grep -oE '^(test|lint|check|build|typecheck)[a-z-]*:' Makefile | sed 's/^/  make /'
[ -d .github/workflows ] && grep -rhE '^\s*(- )?run:' .github/workflows | sed -E 's/^[[:space:]]*(- )?run:[[:space:]]*/  ci: /' | sort -u | head -15
exit 0
