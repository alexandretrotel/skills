#!/usr/bin/env bash
set -uo pipefail

usage() {
  cat <<'TXT'
Report a diagnose-postgres snapshot and, when there is an earlier one, what changed since.
Usage: compare.sh [--json] [--baseline OLD.json] NEW.json
       compare.sh [--json] OLD.json NEW.json
       compare.sh --list DIR
  With only NEW, the baseline is the previous snapshot in the same directory (none: first-run report).
  Fixes logged with log-fix.sh in that directory between the two snapshots are listed.
TXT
}

JSON=0 BASE="" LIST=""
while [ $# -gt 0 ]; do
  case $1 in
    --json)
      JSON=1
      shift
      ;;
    --baseline)
      BASE=$2
      shift 2
      ;;
    --list)
      LIST=$2
      shift 2
      ;;
    -h | --help)
      usage
      exit 0
      ;;
    -*)
      echo "compare.sh: unknown option '$1'" >&2
      exit 2
      ;;
    *) break ;;
  esac
done
command -v jq >/dev/null || {
  echo "compare.sh: jq not found" >&2
  exit 1
}
HERE=$(cd "$(dirname "$0")" && pwd)

if [ -n "$LIST" ]; then
  for f in "$LIST"/*.json; do
    [ -e "$f" ] || {
      echo "compare.sh: no snapshots in $LIST" >&2
      exit 1
    }
    jq -r --arg f "$(basename "$f")" '"\($f)\t\(.meta.now)\t\([.findings[] | select(.sev == "critical")] | length) critical\t\([.findings[] | select(.sev == "warning")] | length) warning"' "$f"
  done
  exit 0
fi

case $# in
  1) NEW=$1 ;;
  2)
    BASE=$1
    NEW=$2
    ;;
  *)
    usage >&2
    exit 2
    ;;
esac
[ -f "$NEW" ] || {
  echo "compare.sh: no such snapshot '$NEW'" >&2
  exit 2
}
DIR=$(cd "$(dirname "$NEW")" && pwd)
if [ -z "$BASE" ]; then
  BASE=$(find "$DIR" -maxdepth 1 -name '*.json' 2>/dev/null | sort | awk -v n="$DIR/$(basename "$NEW")" '$0 == n { print prev; exit } { prev = $0 }')
fi
[ -z "$BASE" ] || [ -f "$BASE" ] || {
  echo "compare.sh: no such snapshot '$BASE'" >&2
  exit 2
}

TMP=$(mktemp -d)
trap 'rm -rf "$TMP"' EXIT
if [ -f "$DIR/fixes.jsonl" ]; then jq -s . "$DIR/fixes.jsonl" >"$TMP/fixes.json"; else echo '[]' >"$TMP/fixes.json"; fi
if [ -n "$BASE" ]; then cp "$BASE" "$TMP/old.json"; else echo 'null' >"$TMP/old.json"; fi

jq -n --slurpfile new "$NEW" --slurpfile old "$TMP/old.json" --slurpfile fixes "$TMP/fixes.json" -f "$HERE/compare.jq" >"$TMP/out.json" ||
  {
    echo "compare.sh: comparison failed" >&2
    exit 1
  }

if [ "$JSON" = 1 ]; then
  cat "$TMP/out.json"
  exit 0
fi

jq -r '
  def line: "- \(.msg) [\(.object)] (\(.id))";
  "## Postgres diagnosis: \(.database) on PostgreSQL \(.version)\(if .replica then " (replica)" else "" end), \(.at[0:16]) UTC",
  "\(.counts.critical) critical · \(.counts.warning) warning · \(.counts.info) info",
  (if (.errors | length) > 0 then "Not checked (no access or not available): \(.errors | keys | join(", "))" else empty end),
  "",
  (if .since == null then "First snapshot for this database: run again later (an hour minimum, daily or weekly is better) to see trends." else
    (.since |
      "### Since last run (\(.from[0:16]) UTC, \(.ago) ago)",
      (.caveats[] | "! \(.)"),
      (if (.resolved | length) > 0 then "Resolved:", (.resolved[] | "  - \(.msg) [\(.object)] (\(.id))") else empty end),
      (if (.new | length) > 0 then "New:", (.new[] | "  - [\(.sev)] \(.msg) [\(.object)] (\(.id))") else empty end),
      (if (.worse | length) > 0 then "Worse:", (.worse[] | "  - \(.was) -> \(.sev): \(.msg) [\(.object)] (\(.id))") else empty end),
      (if (.better | length) > 0 then "Better:", (.better[] | "  - \(.was) -> \(.sev): \(.msg) [\(.object)] (\(.id))") else empty end),
      "Unchanged: \(.unchanged)",
      (if (.fixes | length) > 0 then "Fixes applied in between:", (.fixes[] | "  - \(.at[0:16]) \(.check) \(.object): \(.sql)") else empty end),
      (if (.trends | length) > 0 then "Trends:", (.trends[] | "  - \(.metric): \(.rate)\(if .note then " (\(.note))" else "" end)") else empty end))
  end),
  "",
  (["critical", "warning", "info"][] as $sev
    | [.findings[] | select(.sev == $sev)] as $fs
    | if ($fs | length) > 0 then "### \(($sev[0:1] | ascii_upcase) + $sev[1:])", ($fs[] | line), "" else empty end)
' "$TMP/out.json"
