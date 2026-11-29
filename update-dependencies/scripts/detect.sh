#!/usr/bin/env bash
# update-dependencies detector — READ-ONLY. Prints what a project update run has to deal with:
# ecosystems, lockfiles, pins, release-age cutoffs, GitHub Actions and verification scripts.
# Never installs, updates, or writes anything.
#
# Usage: detect.sh [dir]   (default: current directory)
set -u
export LC_ALL=C NO_UPDATE_NOTIFIER=1 COREPACK_ENABLE_DOWNLOAD_PROMPT=0

have() { command -v "$1" >/dev/null 2>&1; }
hdr()  { printf '\n== %s ==\n' "$1"; }
show() { [ -f "$1" ] && printf '  %s\n' "$1"; }
# grep for keys in a file, printing "file: line"
keys() { local f=$1; shift; [ -f "$f" ] || return 0; grep -nE "$@" "$f" 2>/dev/null | sed "s|^|  $f:|"; }

AGE_RE='minimum-?release-?age|minimumReleaseAge|min-release-age|npmMinimalAgeGate|npmPreapprovedPackages|exclude-newer|install_before|minimum_release_age|cooldown|stabilityDays|^ *before *='

project() {
  local dir=${1:-.}
  cd "$dir" || { echo "no such dir: $dir"; exit 1; }
  echo "project: $(pwd)"
  git rev-parse --show-toplevel >/dev/null 2>&1 && echo "git: $(git branch --show-current 2>/dev/null) — $(git status --porcelain | wc -l | tr -d ' ') uncommitted change(s)"

  hdr "manifests & lockfiles (known)"
  # Examples of common ecosystems, not an exhaustive list: see "other" below.
  local KNOWN="package.json pnpm-workspace.yaml pnpm-lock.yaml bun.lock bun.lockb bunfig.toml yarn.lock .yarnrc.yml .yarnrc package-lock.json npm-shrinkwrap.json .npmrc
    deno.json deno.jsonc deno.lock Cargo.toml Cargo.lock rust-toolchain.toml rust-toolchain
    pyproject.toml uv.lock poetry.lock Pipfile Pipfile.lock requirements.txt requirements-dev.txt constraints.txt setup.py setup.cfg environment.yml pixi.toml pixi.lock
    go.mod go.sum go.work Gemfile Gemfile.lock composer.json composer.lock
    pom.xml build.gradle build.gradle.kts settings.gradle.kts gradle/libs.versions.toml gradle/wrapper/gradle-wrapper.properties
    global.json Directory.Packages.props packages.lock.json Package.swift Package.resolved Podfile Podfile.lock pubspec.yaml pubspec.lock
    mix.exs mix.lock flake.nix flake.lock devbox.json .terraform.lock.hcl Chart.yaml Dockerfile docker-compose.yml compose.yaml .devcontainer/devcontainer.json .pre-commit-config.yaml
    mise.toml .mise.toml mise.local.toml .tool-versions .nvmrc .node-version .python-version .ruby-version
    renovate.json .renovaterc .renovaterc.json .github/renovate.json .github/dependabot.yml .github/dependabot.yaml"
  for f in $KNOWN; do show "$f"; done
  ls *.csproj *.fsproj *.sln 2>/dev/null | sed 's/^/  /'

  hdr "other lock/manifest-like files (unrecognized ecosystems: handle them too)"
  local PRUNE='-name node_modules -o -name target -o -name .git -o -name vendor -o -name dist -o -name build -o -name .venv -o -name venv -o -name __pycache__ -o -name .next -o -name .turbo -o -name Pods -o -name .gradle'
  # shellcheck disable=SC2086
  find . -maxdepth 4 \( $PRUNE \) -prune -o -type f \( -iname '*lock*' -o -iname '*.lock' -o -iname '*requirements*.txt' -o -iname '*.toml' -o -iname 'Dockerfile*' -o -iname '*.nix' \) -print 2>/dev/null \
    | sed 's|^\./||' | while IFS= read -r f; do
        case " $(echo $KNOWN) " in *" $f "*) continue ;; esac
        case "$f" in */*) b=${f##*/}; case " $(echo $KNOWN) " in *" $b "*) continue ;; esac ;; esac   # nested copy of a known file
        echo "  $f"
      done | head -30

  hdr "nested manifests & lockfiles (workspace members, sub-projects)"
  # shellcheck disable=SC2086
  find . -maxdepth 5 \( $PRUNE \) -prune -o -type f -path "./*/*" -print 2>/dev/null | sed 's|^\./||' \
    | while IFS= read -r f; do case " $(echo $KNOWN) " in *" ${f##*/} "*) echo "  $f" ;; esac; done \
    | awk '{print} NR==40{print "  … (truncated)"; exit}'

  hdr "package manager pins"
  keys package.json '"(packageManager|engines|devEngines|volta)"' -A3
  keys mise.toml '.'; keys .mise.toml '.'; keys .tool-versions '.'
  for f in .nvmrc .node-version .python-version .ruby-version rust-toolchain; do [ -f "$f" ] && echo "  $f: $(head -1 "$f")"; done
  keys rust-toolchain.toml 'channel'
  keys .yarnrc.yml 'yarnPath'
  keys go.mod '^(go|toolchain) '
  keys global.json '"version"'
  keys gradle/wrapper/gradle-wrapper.properties 'distributionUrl'
  keys Gemfile.lock -A1 'BUNDLED WITH'
  for f in Dockerfile*; do [ -f "$f" ] && grep -nE '^FROM ' "$f" | sed "s|^|  $f:|"; done

  hdr "release-age cutoffs (supply-chain cooldown) — project files"
  for f in pnpm-workspace.yaml .npmrc bunfig.toml .yarnrc.yml pyproject.toml uv.toml pixi.toml mise.toml .mise.toml deno.json deno.jsonc .bundle/config \
           renovate.json .renovaterc .renovaterc.json .github/renovate.json .github/dependabot.yml .github/dependabot.yaml; do
    keys "$f" -i "$AGE_RE"
  done
  cutoffs_user

  hdr "github actions"
  if [ -d .github/workflows ]; then
    grep -rhoE 'uses:[[:space:]]*[^[:space:]#]+@[^[:space:]]+([[:space:]]*#.*)?' .github/workflows .github/actions 2>/dev/null \
      | sed -E 's/uses:[[:space:]]*//' | sort | uniq -c | sort -rn | sed 's/^/  /'
  else
    echo "  none"
  fi

  hdr "verification scripts"
  [ -f package.json ] && have node && node -e 'const s=require("./package.json").scripts||{};for(const k of Object.keys(s))if(/^(lint|typecheck|check|test|build|format)/.test(k))console.log("  "+k+": "+s[k])' 2>/dev/null
  [ -f Makefile ] && grep -oE '^(test|lint|check|build|typecheck)[a-z-]*:' Makefile | sed 's/^/  make /'
  [ -f justfile ] || [ -f Justfile ] && grep -hoE '^(test|lint|check|build|typecheck)[a-z-]*' [Jj]ustfile | sed 's/^/  just /'
  [ -d .github/workflows ] && grep -rhE '^\s*run:' .github/workflows | sed -E 's/^\s*run:\s*/  ci: /' | sort -u | head -15
}

cutoffs_user() {
  echo "  -- user config (also applies here) --"
  for f in ~/.npmrc ~/.config/pnpm/rc ~/.config/pnpm/config.yaml ~/Library/Preferences/pnpm/rc ~/Library/Preferences/pnpm/config.yaml \
           ~/.bunfig.toml ~/.config/bunfig.toml ~/.yarnrc.yml ~/.config/uv/uv.toml ~/.config/mise/config.toml; do
    keys "$f" -i "$AGE_RE"
  done
  have pnpm && printf '  pnpm minimumReleaseAge (effective): %s\n' "$(pnpm config get minimumReleaseAge 2>/dev/null)"
  have npm  && printf '  npm min-release-age (effective): %s\n' "$(npm config get min-release-age 2>/dev/null)"
  have yarn && [ -f .yarnrc.yml ] && printf '  yarn npmMinimalAgeGate (effective): %s\n' "$(yarn config get npmMinimalAgeGate 2>/dev/null)"
  env | grep -iE 'MINIMUM_RELEASE_AGE|MIN_RELEASE_AGE|EXCLUDE_NEWER|INSTALL_BEFORE' | sed 's/^/  env: /'
}

project "${1:-.}"
