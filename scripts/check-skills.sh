#!/usr/bin/env bash
# Mechanical checks for the rules in AGENTS.md (3, 2, 6, 10). Exits 1 on any failure.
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

[ "$fail" -eq 0 ] && echo "check-skills: OK"
exit "$fail"
