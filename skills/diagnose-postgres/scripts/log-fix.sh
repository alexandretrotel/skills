#!/usr/bin/env bash
set -uo pipefail

usage() {
  cat <<'TXT'
Record a fix applied to a database, so the next compare.sh run can attribute changes to it.
Usage: log-fix.sh SNAPSHOT_OR_DIR CHECK_ID OBJECT SQL
  Appends one JSON line to fixes.jsonl in the snapshot's directory. Run it right after the fix succeeds.
TXT
}
case ${1-} in -h | --help)
  usage
  exit 0
  ;;
esac
[ $# -eq 4 ] || {
  usage >&2
  exit 2
}
command -v jq >/dev/null || {
  echo "log-fix.sh: jq not found" >&2
  exit 1
}
if [ -d "$1" ]; then DIR=$1; elif [ -f "$1" ]; then DIR=$(dirname "$1"); else
  echo "log-fix.sh: no such snapshot or directory '$1'" >&2
  exit 2
fi
jq -cn --arg at "$(date -u +%Y-%m-%dT%H:%M:%S+00:00)" --arg check "$2" --arg object "$3" --arg sql "$4" \
  '{at: $at, check: $check, object: $object, sql: $sql}' >>"$DIR/fixes.jsonl" && chmod 600 "$DIR/fixes.jsonl"
echo "logged in $DIR/fixes.jsonl" >&2
