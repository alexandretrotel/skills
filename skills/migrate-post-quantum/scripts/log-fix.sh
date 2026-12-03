#!/usr/bin/env bash
set -euo pipefail
if [ $# -ne 3 ]; then
  echo "usage: log-fix.sh SCOPE_DIR_OR_SNAPSHOT ITEM_ID \"what was changed\"" >&2
  exit 2
fi
dir=$1
[ -f "$dir" ] && dir=$(dirname "$dir")
[ -d "$dir" ] || { echo "log-fix.sh: no such scope: $dir" >&2; exit 2; }
jq -nc --arg id "$2" --arg what "$3" --arg at "$(date -u +%Y-%m-%dT%H:%M:%SZ)" '{at: $at, id: $id, what: $what}' >>"$dir/fixes.jsonl"
echo "logged in $dir/fixes.jsonl"
