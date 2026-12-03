#!/usr/bin/env bash
set -uo pipefail
here="$(cd "$(dirname "$0")" && pwd)"

usage() {
  echo "usage: compare.sh SNAPSHOT            compare with the previous snapshot of the same scope" >&2
  echo "       compare.sh OLDER NEWER" >&2
  echo "       compare.sh --list [SCOPE_DIR]  list scopes or snapshots" >&2
}
root="${XDG_STATE_HOME:-$HOME/.local/state}/post-quantum"
case "${1:-}" in
  "" | -h | --help) usage; [ -n "${1:-}" ]; exit $? ;;
  --list)
    if [ -n "${2:-}" ]; then
      for f in "$2"/*.json; do [ -f "$f" ] && jq -r --arg f "$f" '"\($f)\t\(.label)\t\([.items[] | select(.status == "pq")] | length)/\([.items[] | select(.status != "n/a" and .status != "no-pq-yet")] | length) pq"' "$f"; done
    else
      find "$root" -mindepth 1 -maxdepth 1 -type d 2>/dev/null | sort
    fi
    exit 0
    ;;
esac
if [ $# -eq 2 ]; then
  old=$1 new=$2
else
  new=$1
  old=$(find "$(dirname "$new")" -maxdepth 1 -name '*.json' | sort | awk -v n="$new" '$0 == n { print prev; exit } { prev = $0 }')
  [ -n "$old" ] || { echo "compare.sh: no earlier snapshot next to $new" >&2; exit 1; }
fi
fixes="$(dirname "$new")/fixes.jsonl"
jq -n -r --slurpfile o "$old" --slurpfile n "$new" --argjson fixes "$( [ -f "$fixes" ] && jq -s . "$fixes" || echo '[]')" \
  --arg today "$(date -u +%Y-%m-%d)" -f "$here/compare.jq"
