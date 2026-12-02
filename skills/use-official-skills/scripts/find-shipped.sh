#!/usr/bin/env bash
# List agent skills shipped inside the project's installed dependencies.
# Usage: find-shipped.sh [project-dir]
# Output: <ecosystem>\t<package>\t<skill name>\t<path to SKILL.md>
set -uo pipefail
cd "${1:-.}" || exit 1

skill_name() {
  sed -n '/^---$/,/^---$/{s/^name:[[:space:]]*//p;}' "$1" | head -n 1 | tr -d '"'"'"
}

emit() { # ecosystem package-dir package-name
  local f
  for f in "$2"/SKILL.md "$2"/skills/*/SKILL.md "$2"/dist/skills/*/SKILL.md "$2"/.agents/skills/*/SKILL.md; do
    [ -f "$f" ] && printf '%s\t%s\t%s\t%s\n' "$1" "$3" "$(skill_name "$f")" "$f"
  done
}

# npm, pnpm, yarn, bun: direct dependencies of the root and of workspace packages.
find . -name node_modules -type d -prune -not -path '*/node_modules/*/node_modules' 2>/dev/null |
  grep -v '/node_modules/.*/node_modules' |
  while read -r nm; do
    for pkg in "$nm"/*/ "$nm"/@*/*/; do
      [ -d "$pkg" ] || continue
      pkg=${pkg%/}
      emit npm "$pkg" "${pkg#"$nm"/}"
    done
  done

# Python: the project's virtualenv(s).
for sp in .venv/lib/python*/site-packages venv/lib/python*/site-packages; do
  [ -d "$sp" ] || continue
  for pkg in "$sp"/*/; do
    pkg=${pkg%/}
    case "$pkg" in *.dist-info|*.egg-info|*/__pycache__) continue ;; esac
    emit python "$pkg" "${pkg##*/}"
  done
done

# Rust: crates resolved in Cargo.lock, from the local registry.
if [ -f Cargo.lock ] && [ -d "${CARGO_HOME:-$HOME/.cargo}/registry/src" ]; then
  awk '/^name = /{n=$3} /^version = /{gsub(/"/,"",n); v=$3; gsub(/"/,"",v); print n "-" v}' Cargo.lock |
    while read -r crate; do
      for dir in "${CARGO_HOME:-$HOME/.cargo}"/registry/src/*/"$crate"; do
        [ -d "$dir" ] && emit rust "$dir" "$crate"
      done
    done
fi

# Go: modules in the build list.
if [ -f go.mod ] && command -v go >/dev/null; then
  go list -m -f '{{.Path}}	{{.Dir}}' all 2>/dev/null | while IFS=$'\t' read -r mod dir; do
    [ -n "$dir" ] && emit go "$dir" "$mod"
  done
fi

# Ruby (Bundler) and PHP (Composer).
if [ -f Gemfile.lock ] && command -v bundle >/dev/null; then
  bundle list --paths 2>/dev/null | while read -r dir; do emit ruby "$dir" "${dir##*/}"; done
fi
if [ -d vendor ] && [ -f composer.lock ]; then
  for pkg in vendor/*/*/; do pkg=${pkg%/}; emit php "$pkg" "${pkg#vendor/}"; done
fi
