#!/usr/bin/env bash
# update-dependencies detector — READ-ONLY. Prints what an update run has to deal with.
# Never installs, updates, or writes anything.
#
# Usage:
#   detect.sh project [dir]   # ecosystems, lockfiles, pins and release-age cutoffs of one project
#   detect.sh global          # package-manager binaries and globally installed tools
set -u
export LC_ALL=C NO_UPDATE_NOTIFIER=1 HOMEBREW_NO_AUTO_UPDATE=1 COREPACK_ENABLE_DOWNLOAD_PROMPT=0

have() { command -v "$1" >/dev/null 2>&1; }
ver()  { have "$1" && { printf '%-10s %s  (%s)\n' "$1" "$("$@" 2>/dev/null | head -1)" "$(command -v "$1")"; }; }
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
  echo "  -- user/global config --"
  for f in ~/.npmrc ~/.config/pnpm/rc ~/.config/pnpm/config.yaml ~/Library/Preferences/pnpm/rc ~/Library/Preferences/pnpm/config.yaml \
           ~/.bunfig.toml ~/.config/bunfig.toml ~/.yarnrc.yml ~/.config/uv/uv.toml ~/.config/mise/config.toml; do
    keys "$f" -i "$AGE_RE"
  done
  have pnpm && printf '  pnpm minimumReleaseAge (effective): %s\n' "$(pnpm config get minimumReleaseAge 2>/dev/null)"
  have npm  && printf '  npm min-release-age (effective): %s\n' "$(npm config get min-release-age 2>/dev/null)"
  have yarn && [ -f .yarnrc.yml ] && printf '  yarn npmMinimalAgeGate (effective): %s\n' "$(yarn config get npmMinimalAgeGate 2>/dev/null)"
  env | grep -iE 'MINIMUM_RELEASE_AGE|MIN_RELEASE_AGE|EXCLUDE_NEWER|INSTALL_BEFORE' | sed 's/^/  env: /'
}

global() {
  cd ~ || exit 1   # keep project pins (packageManager, mise.toml…) from leaking into versions
  hdr "package managers & toolchains"
  ver pnpm --version; ver npm --version; ver yarn --version; ver bun --version; ver deno --version
  ver node --version; ver corepack --version; ver mise --version; ver volta --version; ver fnm --version
  ver uv --version; ver pipx --version; ver rustup --version; ver cargo --version; ver go version; ver brew --version

  hdr "how they were installed (decides the self-update command)"
  for t in pnpm npm yarn bun mise uv; do
    have "$t" || continue
    p=$(command -v "$t"); r=$(readlink -f "$p" 2>/dev/null || echo "$p")
    case "$r" in
      */node_modules/*) how="npm -g" ;;
      */Cellar/*|*/homebrew/*|*/linuxbrew/*) how=homebrew ;;
      */mise/installs/*) how=mise ;;
      */.volta/*) how=volta ;;
      */corepack/*|*/.cache/node/corepack/*) how=corepack ;;
      */pnpm/*|*/.local/share/pnpm/*) how=standalone ;;
      */.bun/*) how=standalone ;;
      */.local/bin/*) how="standalone (or pipx/uv)" ;;
      */.cargo/bin/*) how=cargo ;;
      *) how="unknown ($r)" ;;
    esac
    printf '  %-6s %s\n' "$t" "$how"
  done

  hdr "global packages / tools"
  have pnpm  && { echo "-- pnpm -g"; pnpm ls -g --depth=0 2>/dev/null | tail -n +2 | sed 's/^/  /'; }
  have npm   && { echo "-- npm -g";  npm ls -g --depth=0 2>/dev/null | tail -n +2 | sed 's/^/  /'; }
  have bun   && { echo "-- bun -g";  bun pm ls -g 2>/dev/null | tail -n +2 | sed 's/^/  /'; }
  have yarn  && yarn --version 2>/dev/null | grep -q '^1\.' && { echo "-- yarn global (classic)"; yarn global list 2>/dev/null | grep '^info' | sed 's/^/  /'; }
  have mise  && { echo "-- mise (global config)"; mise ls --global 2>/dev/null | sed 's/^/  /'; }
  have uv    && { echo "-- uv tool"; uv tool list 2>/dev/null | grep -v '^-' | sed 's/^/  /'; }
  have pipx  && { echo "-- pipx"; pipx list --short 2>/dev/null | sed 's/^/  /'; }
  have rustup && { echo "-- rustup"; rustup toolchain list 2>/dev/null | sed 's/^/  /'; }
  have cargo && { echo "-- cargo install"; cargo install --list 2>/dev/null | grep -v '^ ' | sed 's/^/  /';
                  cargo install --list 2>/dev/null | grep -q '^cargo-update ' && echo "  (cargo-update present: cargo install-update -a available)"; }
  have go    && [ -d "$(go env GOPATH 2>/dev/null)/bin" ] && { echo "-- go bin"; ls "$(go env GOPATH)/bin" | sed 's/^/  /'; }
  have brew  && { echo "-- brew outdated"; brew outdated --verbose 2>/dev/null | sed 's/^/  /'; }

  hdr "release-age cutoffs (supply-chain cooldown) — user/global config"
  cutoffs_user
}

case "${1:-}" in
  project) shift; project "$@" ;;
  global)  global ;;
  *) echo "usage: $0 project [dir] | global" >&2; exit 2 ;;
esac
