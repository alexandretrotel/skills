#!/usr/bin/env bash
# Mechanical checks for the rules in AGENTS.md (2, 3, 6, 10, 11). Exits 1 on any failure.
set -uo pipefail
cd "$(dirname "$0")/.." || exit 1

fail=0
err() { printf 'FAIL %s\n' "$*" >&2; fail=1; }
skills=" $(ls skills | tr '\n' ' ') "
# Skills that existed in git history but not anymore.
gone=$(git log --name-only --format= -- skills 2>/dev/null | awk -F/ 'NF>2{print $2}' | sort -u |
  grep -vxF -f <(ls skills))

for n in $skills; do
  f="skills/$n/SKILL.md"
  [ -f "$f" ] || { err "$n: no SKILL.md"; continue; }

  name=$(sed -n '/^---$/,/^---$/{s/^name:[[:space:]]*//p;}' "$f" | head -n1)
  [ "$name" = "$n" ] || err "$n: frontmatter name is '$name'"

  lines=$(wc -l < "$f" | tr -d ' ')
  [ "$lines" -le 100 ] || err "$n: SKILL.md has $lines lines (max 100)"

  cases=$(find "evals/$n" -mindepth 1 -maxdepth 1 -type d -name "$n-*" 2>/dev/null)
  count=$(printf '%s' "$cases" | grep -c . || true)
  [ "$count" -ge 3 ] || err "$n: $count eval cases (min 3)"
  for c in $cases; do
    [ -f "$c/graders/skill-fired.md" ] || err "$n: $(basename "$c") has no skill-fired grader"
  done

  # No mention of a skill this repo removed or renamed.
  for ref in $gone; do
    grep -q "\`$ref\`" "$f" && err "$n: names removed skill '$ref'"
  done
done

# Bundled scripts: syntax, then a smoke run on fixtures. No LLM, no network.
for s in skills/*/scripts/*.sh; do bash -n "$s" 2>/dev/null || err "$s: bash syntax error"; done
command -v shellcheck >/dev/null && { shellcheck -S error skills/*/scripts/*.sh scripts/*.sh >&2 || err "shellcheck errors"; }
for s in skills/*/scripts/*.py; do python3 -m py_compile "$s" 2>/dev/null || err "$s: python syntax error"; done
for s in skills/*/scripts/*.jq; do jq -n -f "$s" 2>&1 | grep -q 'syntax error' && err "$s: jq syntax error"; done

tmp=$(mktemp -d); trap 'rm -rf "$tmp"' EXIT
smoke() { # name, then the command; fails when it exits non-zero
  local name=$1; shift
  "$@" >"$tmp/out" 2>&1 || err "smoke $name: exit $? ($(tail -1 "$tmp/out"))"
}
if [ -d skills/clean-git ]; then
  bash evals/clean-git/fixture.sh "$tmp/git" >/dev/null 2>&1
  (cd "$tmp/git/repo" && bash "$OLDPWD/skills/clean-git/scripts/audit.sh") >"$tmp/audit" 2>&1 || err "smoke clean-git: audit.sh failed"
  grep -q '^feat/squash|.*|squash-merged|' "$tmp/audit" || err "smoke clean-git: squash merge not detected"
  grep -q '^feat/merged|.*|merged|' "$tmp/audit" || err "smoke clean-git: merged branch not detected"
fi
[ -d skills/design-cli ] && cp -R evals/design-cli/fixtures/todo-cli "$tmp/todo" &&
  smoke design-cli bash skills/design-cli/scripts/probe.sh --no-bare -- python3 "$tmp/todo/todo.py"
[ -d skills/infer-writing-style ] && printf 'This is a short sample. It has two sentences, and a comma.\n' >"$tmp/sample.txt" &&
  smoke infer-writing-style env XDG_DATA_HOME="$tmp/xdg" python3 skills/infer-writing-style/scripts/style.py measure "$tmp/sample.txt"
[ -d skills/derive-skills ] && mkdir -p "$tmp/hist" &&
  smoke derive-skills python3 skills/derive-skills/scripts/routines.py "$tmp/hist"
[ -d skills/migrate-post-quantum ] && mkdir -p "$tmp/proj" && {
  bash skills/migrate-post-quantum/scripts/scan.sh project "$tmp/proj" --json 2>/dev/null | jq -e '.items' >/dev/null ||
    err "smoke migrate-post-quantum: scan.sh project --json is not valid"
}

[ "$fail" -eq 0 ] && echo "check-skills: OK"
exit "$fail"
