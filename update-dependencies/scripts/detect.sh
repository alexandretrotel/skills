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

  hdr "manifests & lockfiles"
  for f in package.json pnpm-workspace.yaml pnpm-lock.yaml bun.lock bun.lockb bunfig.toml yarn.lock .yarnrc.yml .yarnrc package-lock.json npm-shrinkwrap.json .npmrc \
           deno.json deno.jsonc deno.lock Cargo.toml Cargo.lock rust-toolchain.toml rust-toolchain \
           pyproject.toml uv.lock poetry.lock requirements.txt go.mod go.sum Gemfile Gemfile.lock composer.json \
           mise.toml .mise.toml mise.local.toml .tool-versions .nvmrc .node-version .python-version \
           renovate.json .renovaterc .renovaterc.json .github/renovate.json .github/dependabot.yml .github/dependabot.yaml; do
    show "$f"
  done
  local nested
  nested=$(find . -name node_modules -prune -o -name target -prune -o -name .git -prune -o \
           \( -name package.json -o -name Cargo.toml -o -name pyproject.toml -o -name go.mod \) -mindepth 2 -print 2>/dev/null | wc -l | tr -d ' ')
  echo "  nested manifests (workspace members): $nested"

  hdr "package manager pins"
  for t in pnpm npm yarn bun deno mise uv cargo; do have "$t" && printf '  installed %-6s %s\n' "$t" "$("$t" --version 2>/dev/null | head -1)"; done
  have go && printf '  installed %-6s %s\n' go "$(go version 2>/dev/null)"
  keys package.json '"(packageManager|engines|devEngines|volta)"' -A3
  keys mise.toml '.'; keys .mise.toml '.'; keys .tool-versions '.'
  for f in .nvmrc .node-version .python-version rust-toolchain; do [ -f "$f" ] && echo "  $f: $(head -1 "$f")"; done
  keys rust-toolchain.toml 'channel'
  keys .yarnrc.yml 'yarnPath'
  keys go.mod '^(go|toolchain) '

  hdr "release-age cutoffs (supply-chain cooldown) — project files"
  for f in pnpm-workspace.yaml .npmrc bunfig.toml .yarnrc.yml pyproject.toml uv.toml mise.toml .mise.toml deno.json deno.jsonc \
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
  [ -f Cargo.toml ] && echo "  cargo check / cargo test"
  [ -f Makefile ] && grep -oE '^(test|lint|check|build)[a-z-]*:' Makefile | sed 's/^/  make /'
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
